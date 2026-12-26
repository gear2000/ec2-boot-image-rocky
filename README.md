# ec2-boot-image-rocky

Rocky Linux 9 and Rocky Linux 10 as bootable OCI images, `config0/ec2-boot-image-rocky` on Docker Hub, public.

| System | Stage 1 tag | Stage 2 tag |
|---|---|---|
| Rocky Linux 9 | `docker.io/config0/ec2-boot-image-rocky:9-stage1` | `docker.io/config0/ec2-boot-image-rocky:9-stage2` |
| Rocky Linux 10 | `docker.io/config0/ec2-boot-image-rocky:10-stage1` | `docker.io/config0/ec2-boot-image-rocky:10-stage2` |

The tag without `-stage1` or `-stage2` names the same image as `<tag>-stage2`. Commit tags use the same pattern, for example `:<commit>-10-stage1` and `:<commit>-10-stage2` beside `:<commit>-10`. The `latest` tag is the same image as `10`.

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
`10-stage1` to disk 0, and unpacks `10-stage2` onto an ext4 disk labelled `TARGET_ROOT` with an
`/etc/fstab`. At each boot, stage 1 runs from RAM, reads S3, and switches root to this OS on disk 1, which
then runs on the kernel of stage 1. That is why stage 1 and stage 2 come from the same release. With
`TRANSITION=kexec`, stage 1 loads the kernel and initrd of `/boot` on disk 1 instead, with:

```
root=LABEL=TARGET_ROOT ro console=ttyS0 selinux=0
```

To add your own packages or units on top of these images, follow [Own images](https://github.com/gear2000/ec2-install-boot/blob/main/docs/own-images.md) in ec2-install-boot.

SELinux is off through `selinux=0`. The image has no SELinux policy and no `/etc/selinux/config`, so its
files need no labels.

## Scripts of stage 2

The key `STAGE2_SCRIPTS` of ec2-install-boot names scripts in S3. An install puts them into
`/etc/ec2-install-boot/stage2.d/` on disk 1 and does nothing else with them. Running them is the work of the
stage 2 image. This is what every stage 2 image has to do:

> At every boot, after the network is online, the image runs every executable file in that directory as root, in
> sorted order, stops at the first failure, output in the journal. An empty or missing directory is not an error.

Here `stage2-scripts.service` does it, with `/usr/local/sbin/stage2-scripts`:

- `journalctl -u stage2-scripts` has the output.
- When a script fails, the unit is failed (`systemctl --failed`). The boot and the SSM agent do not wait for the
  scripts, so they go on.
- Sorted means byte order, so `10-` comes before `9-`.
- The network is online when there are a default route and a name server. After a minute without them the scripts
  run anyway.
- The scripts also wait for the mount of `/data`, on a machine that has one. When its disk is missing they run after
  90 seconds without it. A script that must not write below the mount point begins with `mountpoint -q /data || exit 1`.

An image built `FROM` this one has the unit too. An image from elsewhere needs the same, or `STAGE2_SCRIPTS` does
nothing on it.

## Build and test

```
task build   # builds ec2-boot-image-rocky:9 and :10, and 9-stage1 and 10-stage1
task test    # checks the kernel matches for each pair, puts each on an ext4 disk and boots that in QEMU, also with scripts, and boots each stage 1. Needs /dev/kvm
```

## Proven and not proven

- The stage 1 images are built from the recipe of ec2-install-boot at the commit named in the Taskfile.
- The QEMU test of stage 1 boots its files and checks DHCP, the time server, the ena module, the CA bundle
  and that the SSM agent, sudo and the unit of the scripts are not there. The switch root from stage 1 into
  these images is tested in ec2-install-boot.
- Proven on one `t3.small` on 2026-12-25 with ec2-install-boot, for `37feae4…-9` and `37feae4…-10`: stage 1
  gets its network over ENA, reads S3 over TLS and switches root; the image as stage 2 then runs on the same
  kernel with its own NetworkManager, chronyd synced to `169.254.169.123`, and its SSM agent registered (Run
  Command). No other instance type was tried.
- A `PERSISTENT` filesystem made with the ext4 defaults of a newer e2fsprogs (for example Ubuntu 26.04) is
  refused by the fsck of Rocky 9, and `/data` stays unmounted. Seen on EC2; make it as the ec2-install-boot
  README says.
- An interactive Session Manager shell was not tried. Run Command only.
- The test here runs the scripts of stage 2 in QEMU, from a disk that it made: two in sorted order as root, after a slow
  mount of `/data`, and a first one that fails. The README of ec2-install-boot says what is proven with scripts that an
  install put there, and on EC2.
- Rocky Linux 10 needs an x86-64-v3 CPU. The QEMU test runs with `-cpu host` and the `t3.small` has one, so an older CPU was never tried.

License: Apache License 2.0, see [LICENSE](LICENSE).
