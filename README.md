# ec2-boot-image-rocky

Rocky Linux 9 and Rocky Linux 10 as bootable OCI images, `config0/ec2-boot-image-rocky` on Docker Hub, public:

| Tag | Release |
|---|---|
| `9` and `<commit>-9` | Rocky Linux 9 |
| `10` and `<commit>-10` | Rocky Linux 10 |
| `latest` and `<commit>` | the same image as `10` |

Each tag `<tag>` has a stage 1 image `<tag>-stage1` beside it, for example `10-stage1` and `<commit>-10-stage1`.

Ordinary Docker base images have no kernel, no initrd and no init. These have:

- the stock Rocky kernel and one initrd in `/boot`, not tied to one host (5.14 in 9, 6.12 in 10)
- systemd, DHCP on ethernet and DNS with NetworkManager
- the AWS SSM agent, started at boot, and sudo for its `ssm-user`
- chrony, which takes the time from the Amazon Time Sync Service at `169.254.169.123`

There is no SSH server, no cloud-init and no password. Access is through SSM.

Both come from the one Dockerfile. The build argument `RELEASE` is the major release, `9` or `10`.

## The stage 1 images

A stage 1 image is a small memory OS built from the image of the same tag by the recipe in
[ec2-install-boot](https://github.com/gear2000/ec2-install-boot): the same kernel, systemd,
NetworkManager, chrony and the small part of the ec2-install-boot CLI. It has no SSM agent, no sudo, no
dnf and no install code. It is an image `FROM scratch` with three files: `stage1-vmlinuz`,
`stage1-initrd.img` and `stage1.sha256`.

## How ec2-install-boot uses it

ec2-install-boot boots every machine from disk 0. Its stage 0 writes the stage 1 files of, for example,
`10-stage1` to disk 0, and unpacks `10` (stage 2) onto an ext4 disk labelled `TARGET_ROOT` with an
`/etc/fstab`. At each boot, stage 1 runs from RAM, reads S3, and switches root to this OS on disk 1, which
then runs on the kernel of stage 1. That is why stage 1 and stage 2 come from the same release. With
`TRANSITION=kexec`, stage 1 loads the kernel and initrd of `/boot` on disk 1 instead, with:

```
root=LABEL=TARGET_ROOT ro console=ttyS0 selinux=0
```

Add a layer on top of the image for more behaviour. Stage 1 must have the kernel of stage 2: use the
`<commit>-<release>-stage1` tag of the same commit and release as the base of your stage 2 (`9`, `10` and
`latest` move), or `TRANSITION=kexec`.

SELinux is off through `selinux=0`. The image has no SELinux policy and no `/etc/selinux/config`, so its
files need no labels.

## Build and test

```
task build   # builds ec2-boot-image-rocky:9 and :10, and 9-stage1 and 10-stage1
task test    # puts each on an ext4 disk and boots that in QEMU, and boots each stage 1. Needs /dev/kvm
```

## Not proven

- The stage 1 images are built from the recipe of ec2-install-boot at the commit named in the Taskfile.
- The QEMU test of stage 1 boots its files and checks DHCP, the time server and the missing SSM agent and
  sudo. The switch root from stage 1 into these images is tested in ec2-install-boot.
- They ran on one real EC2 instance only: on 2026-12-25 ec2-install-boot installed Rocky 9.9 and Rocky 10.3 on a `t3.small`, and SSM Run Command reached each over ENA. No other instance type was tried.
- An interactive Session Manager shell was not tried.
- QEMU has no ENA network card and no EC2 credentials. The QEMU test gets its DHCP address through virtio, and shows that the SSM agent starts, not that it registers.
- QEMU cannot reach `169.254.169.123`. The QEMU test shows that chronyd is enabled, runs and has that server. That it syncs the clock was seen on the one EC2 instance of 2026-12-25 only, in both releases.
- Rocky Linux 10 needs an x86-64-v3 CPU. The QEMU test runs with `-cpu host` and the `t3.small` has one, so an older CPU was never tried.

License: Apache License 2.0, see [LICENSE](LICENSE).
