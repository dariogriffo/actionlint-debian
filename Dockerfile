FROM debian:bookworm

ARG actionlint_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG RELEASE

RUN mkdir -p /output/usr/bin
RUN mkdir -p /output/usr/share/doc/actionlint
RUN mkdir -p /output/usr/share/man/man1
RUN mkdir -p /output/DEBIAN

COPY ${RELEASE}/actionlint /output/usr/bin/
COPY ${RELEASE}/man/actionlint.1 /output/usr/share/man/man1/
RUN gzip -9n /output/usr/share/man/man1/actionlint.1
COPY output/DEBIAN/control /output/DEBIAN/
COPY output/DEBIAN/postinst /output/DEBIAN/postinst
COPY output/copyright /output/usr/share/doc/actionlint/
COPY output/changelog.Debian /output/usr/share/doc/actionlint/
COPY output/README.md /output/usr/share/doc/actionlint/

RUN sed -i "s/FULL_VERSION/$FULL_VERSION/" /output/usr/share/doc/actionlint/changelog.Debian
RUN sed -i "s/actionlint_VERSION/$actionlint_VERSION/" /output/DEBIAN/control
RUN sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control
RUN sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control

# A 002 umask on the build host leaks into COPY'd files (trap 35)
RUN chmod -R u=rwX,go=rX /output && chmod 755 /output/usr/bin/actionlint /output/DEBIAN/postinst

RUN dpkg-deb -Zxz --build /output /actionlint_${FULL_VERSION}.deb
