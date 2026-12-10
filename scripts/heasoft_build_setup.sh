# Shared setup and teardown for compiled HEASoft-family packages.
#
# Sourced from package build.sh scripts. Expects $PREFIX and $HEA_SUBDIR.

# Prepare platform-specific configure settings and mask macOS Tk.
heasoft_build_setup() {
    HEASOFT_OSTYPE=$(uname)

    if [ "$HEASOFT_OSTYPE" = "Darwin" ]; then
        # Remove extra @rpath needed for Perl pipelines, e.g. xrtpipeline.
        for conf in $(find . -type f -name "configure" -path "*BUILD_DIR*"); do
            sed -i '' 's|-Wl,-rpath,\\$HD_TOP_EXEC_PFX/lib||g' "$conf"
        done

        if [ "$OSX_ARCH" = "x86_64" ]; then
            for conf in $(find . -type f -name "configure" -path "*BUILD_DIR*"); do
                sed -i '' 's/^.*PYTHON_LIBRARY=.*$/PYTHON_LIBRARY=-Wl,-undefined,dynamic_lookup/' "$conf"
            done
            export CXXFLAGS="${CXXFLAGS} -D_LIBCPP_DISABLE_AVAILABILITY"
        fi
    fi

    # Avoid relying on tools leaking in from the host environment when present.
    if [ -x "$PREFIX/bin/make" ]; then
        export MAKE="$PREFIX/bin/make"
    fi
    if [ -x "$PREFIX/bin/perl" ]; then
        export PERL="$PREFIX/bin/perl"
    fi

    bash BUILD_DIR/fix-x11-conda.sh "$PREFIX"

    if [ "$HEASOFT_OSTYPE" = "Darwin" ]; then
        mv "$PREFIX/lib/libtk8.6.dylib" "$PREFIX/lib/libtk8.6.dylib.off"
    fi
}

# Restore macOS Tk and make installed shared libraries writable for rpath fixes.
heasoft_build_teardown() {
    if [ "$HEASOFT_OSTYPE" = "Darwin" ]; then
        mv "$PREFIX/lib/libtk8.6.dylib.off" "$PREFIX/lib/libtk8.6.dylib"
    fi

    # Keep libraries writable so rattler-build can adjust their rpaths.
    find "$PREFIX/$HEA_SUBDIR/lib" -type f ! -type l -name "*$SHLIB_EXT*" \
        -exec chmod 755 {} \;
}

# Assemble the Linux FV runtime tree from the installed Tcl/Tk components.
# Called from BUILD_DIR after FV has been installed.
assemble_fv_linux() {
    local fv_dir="$PREFIX/$HEA_SUBDIR/lib/fv"
    local fv_tklib="$fv_dir/tklib"
    local itcldir
    local itkdir
    local tixdir

    itcldir=$(find "$PREFIX/lib" -type d -name 'itcl*' | xargs basename)
    itkdir=$(find "$PREFIX/$HEA_SUBDIR/lib" -type d -name 'itk*' | xargs basename)
    tixdir=$(find "$PREFIX/$HEA_SUBDIR/lib" -type d -name 'Tix*' | xargs basename)
    mkdir -p "$fv_tklib/xpa"
    cp -rL "$PREFIX"/lib/tcl8* "$fv_tklib"/.
    cp -rL "$PREFIX"/lib/tk8* "$fv_tklib"/.
    cp -rL "$PREFIX/lib/$itcldir" "$fv_tklib"/.
    rm -f "$fv_tklib/$itcldir"/libitcl*
    cp -rL "$PREFIX/$HEA_SUBDIR/lib/$itkdir" "$fv_tklib"/.
    cp -rL "$PREFIX/$HEA_SUBDIR/lib"/iwidgets* "$fv_tklib"/.
    cp -rL "$PREFIX/$HEA_SUBDIR/lib/pow" "$fv_tklib"/.
    cp -rL "$PREFIX/$HEA_SUBDIR/lib/$tixdir" "$fv_tklib"/.
    cp ../tcltk/xpa/pkgIndex.tcl "$fv_tklib/xpa"/.
    cp ../tcltk/xpa/test.tcl "$fv_tklib/xpa"/.
    find "$fv_tklib" -type f -exec sed -i.bak "s/-encoding utf-8//g" {} +
    find "$fv_tklib" -type f -name '*.bak' -exec rm -f {} +
    ln -s "$fv_tklib" "$PREFIX/$HEA_SUBDIR/bin"/.
    ln -s "$fv_tklib/$tixdir" "$PREFIX/$HEA_SUBDIR/bin"/.
    ln -s "$PREFIX/$HEA_SUBDIR/lib/$itkdir/lib$itkdir.so" "$PREFIX/$HEA_SUBDIR/lib"/.
    ln -s "$PREFIX/$HEA_SUBDIR/lib/$tixdir/lib$tixdir.so" "$PREFIX/$HEA_SUBDIR/lib"/.
    ln -s "$PREFIX/lib/$itcldir/lib$itcldir.so" "$PREFIX/lib"/.
    cp -r ../ftools/guis/fv/class "$fv_dir"/.
    cp -r ../ftools/guis/fv/doc "$fv_dir"/.
    cp -r ../tcltk/pow/*.html "$fv_dir/doc"/.
    ln -s "$fv_dir/doc" "$PREFIX/$HEA_SUBDIR/bin"/.
    ln -s "$fv_dir/class" "$PREFIX/$HEA_SUBDIR/bin"/.
}

# Install shell and C-shell activation/deactivation hooks for HEASoft.
install_heasoft_activation() {
    mkdir -p "$PREFIX/etc/conda/activate.d"
    mkdir -p "$PREFIX/etc/conda/deactivate.d"

    cat <<EOF >"$PREFIX/etc/conda/activate.d/heainit.sh"
#!/bin/bash
export HEADAS=\$CONDA_PREFIX/$HEA_SUBDIR
echo "activating heasoft in \$HEADAS"
source \$HEADAS/BUILD_DIR/headas-init.sh
# fix conda x11 for mac
if [ -f \$CONDA_PREFIX/$HEA_SUBDIR/BUILD_DIR/fix-x11-conda.sh ]; then
    bash \$CONDA_PREFIX/$HEA_SUBDIR/BUILD_DIR/fix-x11-conda.sh \$CONDA_PREFIX
fi
EOF
    chmod +x "$PREFIX/etc/conda/activate.d/heainit.sh"

    cat <<EOF >"$PREFIX/etc/conda/activate.d/heainit.csh"
#!/bin/csh
setenv HEADAS \$CONDA_PREFIX/$HEA_SUBDIR
echo "activating heasoft in \$HEADAS"
source \$HEADAS/BUILD_DIR/headas-init.csh
EOF
    chmod +x "$PREFIX/etc/conda/activate.d/heainit.csh"

    cp "$PREFIX/$HEA_SUBDIR/BUILD_DIR/headas-uninit."*sh "$PREFIX/etc/conda/deactivate.d/"
}
