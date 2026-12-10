FROM mambaorg/micromamba:2.10.0

# Allow the container user's UID/GID to match the host user,
# so bind-mounted directories (and output/) have correct ownership.
ARG UID=1000
ARG GID=1000
USER root
RUN usermod -o -u ${UID} $MAMBA_USER && \
    groupmod -o -g ${GID} $MAMBA_USER && \
    chown -R $MAMBA_USER:$MAMBA_USER /home/$MAMBA_USER
USER $MAMBA_USER

RUN micromamba install -y -n base -c conda-forge rattler-build && \
    micromamba clean --all --yes

WORKDIR /work

# Activate the base environment by default
ARG MAMBA_DOCKERFILE_ACTIVATE_DEFAULT_ENV=true
