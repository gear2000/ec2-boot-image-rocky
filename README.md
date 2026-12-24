# ec2-boot-image-rocky

Rocky Linux 9 as a bootable OCI image, `config0/ec2-boot-image-rocky` on Docker Hub, public.
Ordinary Docker base images have no kernel, no initrd and no init. This one has:

- the stock Rocky kernel and one initrd in `/boot`, not tied to one host
- systemd, DHCP on ethernet and DNS with NetworkManager
- the AWS SSM agent, started at boot

There is no SSH server, no cloud-init and no password. Access is through SSM.

## How ec2-install-boot uses it

ec2-install-boot runs from RAM on an x86 Nitro EC2 instance. It unpacks this image onto an ext4 disk
labelled `TARGET_ROOT`, adds `/etc/fstab`, copies the kernel and the initrd to a GRUB disk, and boots them with:

```
root=LABEL=TARGET_ROOT ro console=ttyS0 selinux=0
```

Add a layer on top of the image for more behaviour.

SELinux is off through `selinux=0`. The image has no SELinux policy and no `/etc/selinux/config`, so its
files need no labels.

The image has no `fsck.ext4`, so the root disk is not checked at boot. The kernel still replays the ext4 journal.

## Build and test

```
task build   # builds the image
task test    # puts it on an ext4 disk and boots that in QEMU. Needs /dev/kvm
```

## Not proven

- It has never run on a real EC2 instance.
- QEMU has no ENA network card. The test loads the ENA driver but gets its DHCP address through virtio.
- QEMU has no EC2 credentials. The test shows that the SSM agent starts, not that it registers.
