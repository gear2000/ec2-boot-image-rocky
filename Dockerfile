# Rocky Linux that ec2-install-boot can put on a disk and boot on an x86 Nitro EC2 instance.
# RELEASE is the major release: 9 or 10.

ARG RELEASE
FROM rockylinux/rockylinux:${RELEASE}
LABEL org.opencontainers.image.source=https://github.com/gear2000/ec2-boot-image-rocky
# dracut-config-generic makes dracut build an initrd that is not host-specific (hostonly="no").
RUN dnf install -y --setopt=install_weak_deps=False \
      kernel-core dracut-config-generic systemd NetworkManager e2fsprogs sudo \
      https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/linux_amd64/amazon-ssm-agent.rpm \
 && dnf clean all
COPY rootfs/ /
# The kernel package leaves its kernel in /lib/modules. grubby, which is not installed, would copy it to /boot.
# An empty machine-id makes each instance generate its own at its first boot.
RUN systemctl enable NetworkManager amazon-ssm-agent \
 && cp /lib/modules/*/vmlinuz "/boot/vmlinuz-$(ls /lib/modules)" \
 && : > /etc/machine-id
