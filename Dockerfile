# Rocky Linux 9 that ec2-install-boot can put on a disk and boot on an x86 Nitro EC2 instance.

FROM rockylinux/rockylinux:9
LABEL org.opencontainers.image.source=https://github.com/gear2000/ec2-boot-image-rocky
# dracut-config-generic makes dracut build an initrd that is not host-specific (hostonly="no").
# ponytail: no e2fsprogs, so the root disk is never checked with fsck. The kernel only replays the ext4 journal.
RUN dnf install -y --setopt=install_weak_deps=False \
      kernel-core dracut-config-generic systemd NetworkManager \
      https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/linux_amd64/amazon-ssm-agent.rpm \
 && dnf clean all
COPY rootfs/ /
# The kernel package leaves its kernel in /lib/modules. grubby, which is not installed, would copy it to /boot.
# An empty machine-id makes each instance generate its own at its first boot.
RUN systemctl enable NetworkManager amazon-ssm-agent \
 && cp /lib/modules/*/vmlinuz "/boot/vmlinuz-$(ls /lib/modules)" \
 && : > /etc/machine-id
