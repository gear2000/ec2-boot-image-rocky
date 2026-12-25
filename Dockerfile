# Rocky Linux that ec2-install-boot can put on a disk and boot on an x86 Nitro EC2 instance.
# RELEASE is the major release: 9 or 10.

ARG RELEASE
FROM rockylinux/rockylinux:${RELEASE}
LABEL org.opencontainers.image.source=https://github.com/gear2000/ec2-boot-image-rocky
# dracut-config-generic makes dracut build an initrd that is not host-specific (hostonly="no").
RUN dnf install -y --setopt=install_weak_deps=False \
      kernel-core dracut-config-generic systemd NetworkManager e2fsprogs sudo chrony \
      https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/linux_amd64/amazon-ssm-agent.rpm \
 && dnf clean all
COPY rootfs/ /
# The kernel package leaves its kernel in /lib/modules. grubby, which is not installed, would copy it to /boot.
# chrony takes the time from the Amazon Time Sync Service only. The grep fails the build if the pool line changed.
# An empty machine-id makes each instance generate its own at its first boot.
RUN systemctl enable NetworkManager amazon-ssm-agent chronyd stage2-scripts \
 && cp /lib/modules/*/vmlinuz "/boot/vmlinuz-$(ls /lib/modules)" \
 && sed -i 's/^pool .*/server 169.254.169.123 prefer iburst minpoll 4 maxpoll 4/' /etc/chrony.conf \
 && [ "$(grep -E '^(pool|server) ' /etc/chrony.conf)" = 'server 169.254.169.123 prefer iburst minpoll 4 maxpoll 4' ] \
 && : > /etc/machine-id
