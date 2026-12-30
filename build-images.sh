#!/bin/bash

#
# Copyright (C) 2026 Nethesis S.r.l.
# SPDX-License-Identifier: GPL-3.0-or-later
#

# Terminate on error
set -e

# Prepare variables for later use
images=()
# The image will be pushed to GitHub container registry
repobase="${REPOBASE:-ghcr.io/nethserver}"
# Configure the image name
reponame="calrs"
# Node.js 25+ no longer ships Corepack, install it from npm
# renovate: datasource=npm packageName=corepack
corepack_version=0.37.0
calrs_image="ghcr.io/olivierlambert/calrs:2.0.4"

# Print the version of an image, without a variant such as -alpine
image_version() {
    local tag="${1##*:}"
    echo "${tag%%-*}"
}

# Write the upstream version in metadata.json for the About page, put the file back on exit
metadata_backup=$(mktemp)
cp ui/public/metadata.json "${metadata_backup}"
trap 'cp "${metadata_backup}" ui/public/metadata.json; rm -f "${metadata_backup}"' EXIT
jq --arg calrs "$(image_version "${calrs_image}")" \
    '.upstream_name = "calrs \($calrs)"' \
    "${metadata_backup}" > ui/public/metadata.json

# Create a new empty container image
container=$(buildah from scratch)

# Reuse existing nodebuilder-calrs container, to speed up builds
if ! buildah containers --format "{{.ContainerName}}" | grep -q nodebuilder-calrs; then
    echo "Pulling NodeJS runtime..."
    buildah from --name nodebuilder-calrs -v "${PWD}:/usr/src:Z" docker.io/library/node:26.15.1-slim
    buildah run nodebuilder-calrs sh -c "npm install -g corepack@${corepack_version} && corepack enable"
fi

echo "Build static UI files with node..."
buildah run \
    --workingdir=/usr/src/ui \
    --env="NODE_OPTIONS=--openssl-legacy-provider" \
    nodebuilder-calrs \
    sh -c "yarn install && yarn build"

# Add imageroot directory to the container image
buildah add "${container}" imageroot /imageroot
buildah add "${container}" ui/dist /ui

buildah config --entrypoint=/ \
    --label="org.nethserver.authorizations=traefik@node:routeadm" \
    --label="org.nethserver.tcp-ports-demand=1" \
    --label="org.nethserver.rootfull=0" \
    --label="org.nethserver.min-core=3.20.1" \
    --label="org.nethserver.images=${calrs_image}" \
    "${container}"
# Commit the image
buildah commit "${container}" "${repobase}/${reponame}"

# Append the image URL to the images array
images+=("${repobase}/${reponame}")

#
# NOTICE:
#
# It is possible to build and publish multiple images.
#
# 1. create another buildah container
# 2. add things to it and commit it
# 3. append the image url to the images array
#

#
# Setup CI when pushing to Github. 
# Warning! docker::// protocol expects lowercase letters (,,)
if [[ -n "${CI}" ]]; then
    # Set output value for Github Actions
    printf "images=%s\n" "${images[*],,}" >> "${GITHUB_OUTPUT}"
else
    # Just print info for manual push
    printf "Publish the images with:\n\n"
    for image in "${images[@],,}"; do printf "  buildah push %s docker://%s:%s\n" "${image}" "${image}" "${IMAGETAG:-latest}" ; done
    printf "\n"
fi
