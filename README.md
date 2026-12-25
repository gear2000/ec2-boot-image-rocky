# ec2-boot-image-rocky

Rocky Linux 9 and Rocky Linux 10 as bootable OCI images, `config0/ec2-boot-image-rocky` on Docker Hub, public:

| Tag | Release |
|---|---|
| `9` and `<commit>-9` | Rocky Linux 9 |
| `10` and `<commit>-10` | Rocky Linux 10 |
| `latest` and `<commit>` | the same image as `10` |

Ordinary Docker base images have no kernel, no initrd and no init. These have:

- the stock Rocky kernel and one initrd in `/boot`, not tied to one host (5.14 in 9, 6.12 in 10)
- systemd, DHCP on ethernet and DNS with NetworkManager
- the AWS SSM agent, started at boot, and sudo for its `ssm-user`
- chrony, which takes the time from the Amazon Time Sync Service at `169.254.169.123`

There is no SSH server, no cloud-init and no password. Access is through SSM.

Both come from the one Dockerfile. The build argument `RELEASE` is the major release, `9` or `10`.

## How ec2-install-boot uses it

ec2-install-boot runs from RAM on an x86 Nitro EC2 instance. It unpacks this image onto an ext4 disk
labelled `TARGET_ROOT`, adds `/etc/fstab`, copies the kernel and the initrd to a GRUB disk, and boots them with:

```
root=LABEL=TARGET_ROOT ro console=ttyS0 selinux=0
```

Add a layer on top of the image for more behaviour.

SELinux is off through `selinux=0`. The image has no SELinux policy and no `/etc/selinux/config`, so its
files need no labels.

## Build and test

```
task build   # builds ec2-boot-image-rocky:9 and ec2-boot-image-rocky:10
task test    # puts each on an ext4 disk and boots that in QEMU. Needs /dev/kvm
```

## Not proven

- They ran on one real EC2 instance only: on 2026-12-25 ec2-install-boot installed Rocky 9.9 and Rocky 10.3 on a `t3.small`, and SSM Run Command reached each over ENA. No other instance type was tried.
- An interactive Session Manager shell was not tried.
- QEMU has no ENA network card and no EC2 credentials. The QEMU test gets its DHCP address through virtio, and shows that the SSM agent starts, not that it registers.
- QEMU cannot reach `169.254.169.123`. The QEMU test shows that chronyd is enabled, runs and has that server. That it syncs the clock was seen on the one EC2 instance of 2026-12-25 only, in both releases.
- Rocky Linux 10 needs an x86-64-v3 CPU. The QEMU test runs with `-cpu host` and the `t3.small` has one, so an older CPU was never tried.

License: Apache License 2.0, see [LICENSE](LICENSE).
