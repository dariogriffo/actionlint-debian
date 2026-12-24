actionlint_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$actionlint_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <actionlint_version> <build_version> [architecture]"
    echo "Example: $0 1.7.12 1 arm64"
    echo "Example: $0 1.7.12 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, i386, armhf, all"
    exit 1
fi

# Map a Debian architecture to upstream's asset suffix. Upstream's Linux
# builds are static Go binaries (CGO off), so the package has no runtime
# library dependencies and the same file serves every suite. Upstream's armv6
# build is used for armhf (ARMv7 hard-float runs ARMv6 code).
get_actionlint_release() {
    local arch=$1
    case "$arch" in
        "amd64") echo "actionlint_${actionlint_VERSION}_linux_amd64" ;;
        "arm64") echo "actionlint_${actionlint_VERSION}_linux_arm64" ;;
        "i386")  echo "actionlint_${actionlint_VERSION}_linux_386" ;;
        "armhf") echo "actionlint_${actionlint_VERSION}_linux_armv6" ;;
        *) echo "" ;;
    esac
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local release

    release=$(get_actionlint_release "$build_arch")
    if [ -z "$release" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64, i386, armhf"
        return 1
    fi

    echo "Building for architecture: $build_arch using $release"

    rm -rf "$release" || true
    rm -f "${release}.tar.gz" || true

    if ! wget -q "https://github.com/rhysd/actionlint/releases/download/v${actionlint_VERSION}/${release}.tar.gz"; then
        echo "❌ Failed to download actionlint for $build_arch"
        return 1
    fi

    # Tarballs are flat: actionlint, man/actionlint.1, LICENSE.txt,
    # README.md, docs/*.md. Extract into a per-release directory.
    mkdir -p "$release"
    if ! tar -xf "${release}.tar.gz" -C "$release"; then
        echo "❌ Failed to extract actionlint for $build_arch"
        return 1
    fi
    rm -f "${release}.tar.gz"

    if [ ! -f "$release/actionlint" ] || [ ! -f "$release/man/actionlint.1" ]; then
        echo "❌ Unexpected tarball layout: $release/actionlint or $release/man/actionlint.1 not found"
        return 1
    fi

    # One package for every suite: upstream ships one binary per architecture.
    # The fixed ~griffo keeps it below a distro's own build of the same version.
    FULL_VERSION="$actionlint_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "actionlint-$build_arch" \
        --build-arg actionlint_VERSION="$actionlint_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg RELEASE="$release"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "actionlint-$build_arch")"
    if ! docker cp "$id:/actionlint_$FULL_VERSION.deb" - > "./actionlint_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./actionlint_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    rm -rf "$release" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

if [ "$ARCH" = "all" ]; then
    echo "🚀 Building actionlint $actionlint_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # Every Linux architecture upstream publishes that the mirror carries
    ARCHITECTURES=("amd64" "arm64" "i386" "armhf")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi
        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la actionlint_*.deb
else
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi
