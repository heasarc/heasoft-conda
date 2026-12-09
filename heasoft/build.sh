#!/bin/bash

set -e
set -o pipefail

HEA_SUBDIR=heasoft

source "$RECIPE_DIR/../scripts/heasoft_build_setup.sh"
# Apply shared platform fixes and prepare the build environment.
heasoft_build_setup


configure_args=(
    --prefix=$PREFIX/$HEA_SUBDIR
    --enable-collapse=all
    --x-includes=$PREFIX/include
    --x-libraries=$PREFIX/lib
    --with-tcl=$PREFIX/lib
    --with-fgsl=$PREFIX
    --with-gsl=$PREFIX
    --with-fftw=$PREFIX
)

if [ "$HEASOFT_OSTYPE" = "Linux" ]; then
    configure_args+=("--with-tk=$PREFIX/lib")
fi


# configure, build, install:
cd BUILD_DIR
./configure "${configure_args[@]}" 2>&1 | tee config.txt || false
# Sometimes issues like: -DPACKAGE_STRING=tcl 8.6; 2 steps so it works on mac
find .. -name 'hmakerc' -exec sed -i.bak 's/tcl\\ 8.6/tcl_8.6/g' {} +
find .. -name 'hmakerc.bak' -delete

make all 2>&1 | tee build.txt || false
tar -zcvf logs.tgz config.txt build.txt
rm -rf config.txt build.txt hd_install.o
make install 2>&1 | tee install.txt || false


# for xspec local models
cp ../Xspec/BUILD_DIR/hmakerc $PREFIX/$HEA_SUBDIR/bin/
cp ../Xspec/BUILD_DIR/Makefile-std $PREFIX/$HEA_SUBDIR/bin/

# Copy fix-x11-conda.sh; we are inside BUILD_DIR
cp fix-x11-conda.sh $PREFIX/$HEA_SUBDIR/BUILD_DIR/

if [ "$HEASOFT_OSTYPE" = "Linux" ]; then
    # Assemble the FV runtime tree from the installed Tcl/Tk components.
    assemble_fv_linux
fi

# Restore masked libraries and finalize installed shared-library permissions.
heasoft_build_teardown


# Install conda activation and deactivation hooks.
install_heasoft_activation
