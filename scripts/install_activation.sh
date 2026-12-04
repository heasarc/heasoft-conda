#!/bin/bash
# Install conda activation and deactivation scripts.
#
# Called from package build.sh scripts. Expects $PREFIX and
# $HEA_SUBDIR to be set by the caller.

set -e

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
