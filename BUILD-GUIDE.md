# 小米 6（sagit）自定义 Recovery 编译教程

目标：把 `mi6-custom` 源码编译成 **`OrangeFox-R12.0_1-sagit-custom.img`**，然后刷入小米 6。

> 这份教程按当前 `mi6-custom` 工程和它的 GitHub Actions 工作流编写。
> 我这台 Windows 没有 Linux/WSL/Docker，也没有管理员权限，**没有在本地跑完整编译**；下面的命令是给 GitHub Actions 或 Ubuntu 22.04 用的。第一次构建如果报错，把 `build.log` 最后 100 行发出来即可继续修。

---

## 0. 先选路线

| 路线 | 适合谁 | 需要 | 首次耗时 | 推荐度 |
|---|---|---|---|---|
| **A. GitHub Actions** | 没有 Linux、不想装环境 | GitHub 账号 | 1–3 小时（含排队） | ⭐⭐⭐⭐⭐ |
| **B. 本地 Ubuntu 22.04** | 有 Linux 机器/双系统 | 150 GB 空闲 SSD、16 GB+ 内存 | 2–4 小时 | ⭐⭐⭐⭐ |
| **C. Windows + WSL2** | 只有 Windows，但能装 WSL | 管理员权限、150 GB | 2–4 小时 | ⭐⭐⭐ |

**最推荐 A**：不用本地 80 GB 源码，不挑电脑，构建失败也能下载日志。

---

# 路线 A：GitHub Actions 云编译（推荐）

## A1. 准备源码包

下载：

```
mi6-custom-sagit-source.zip
```

解压后得到 `mi6-custom` 文件夹，里面应该有：

```
mi6-custom/
├─ .github/workflows/build.yml
├─ device/xiaomi/sagit/
├─ build.sh
├─ README.md
└─ CHANGELOG.md
```

> 注意：`.github` 是隐藏风格的目录。Windows 资源管理器要开启“显示隐藏的项目”，或者用 `dir /a` 确认它存在。

## A2. 新建 GitHub 仓库

1. 登录 GitHub。
2. 右上角 **+ → New repository**。
3. 名称随意，例如 `sagit-custom-recovery`。
4. 选择 **Public**（公开仓库的 Actions 分钟数免费；私有仓库也有免费额度，但公开更省事）。
5. **不要**勾选 “Add a README file”“Add .gitignore”“Choose a license”，保持空仓库。
6. 点 **Create repository**。

## A3. 上传源码

### 方式 1：网页上传（不用 Git）

1. 在空仓库页面点 **uploading an existing file**。
2. 打开解压后的 `mi6-custom` 文件夹，**进入文件夹内部**。
3. 全选里面的内容：`.github`、`device`、`build.sh`、`README.md`、`CHANGELOG.md`、`.gitignore`。
4. 拖到 GitHub 上传框。
5. Commit message 填 `sagit custom recovery source`，点 **Commit changes**。

> 关键：上传后仓库根目录应该直接看到 `.github`、`device`、`build.sh`，而不是 `mi6-custom/.github` 多一层。工作流只认根目录的 `.github/workflows/build.yml`。
>
> 如果网页上传不识别 `.github` 文件夹：仓库页面 → **Add file → Create new file** → 文件名直接输入 `.github/workflows/build.yml` → 把本地这个文件的内容粘进去 → Commit。

### 方式 2：命令行（有 Git 时）

```bash
cd mi6-custom
git init
git add -A
git commit -m "sagit custom recovery source"
git branch -M main
git remote add origin https://github.com/<你的用户名>/sagit-custom-recovery.git
git push -u origin main
```

## A4. 启用并运行 Actions

1. 打开仓库顶部的 **Actions**。
2. 如果是第一次，点 **I understand my workflows, go ahead and enable them**。
3. 左侧选择 **Build sagit custom recovery**。
4. 右侧点 **Run workflow** → 分支选 `main` → **Run workflow**。
5. 刷新页面，会出现一个黄色/绿色的运行记录。

工作流会依次做：

1. 释放 runner 磁盘；
2. 安装 Ubuntu 22.04 构建依赖（Python 2.7、OpenJDK 11、repo 等）；
3. `repo sync` OrangeFox `fox_12.1`；
4. 放入官方 sagit `fox_9.0` 设备树，再覆盖我们的 `mi6-custom/device/xiaomi/sagit`；
5. `lunch twrp_sagit-eng`；
6. `mka adbd recoveryimage`；
7. 收集并上传 artifact。

首次同步源码较慢，整体通常 **1–3 小时**。GitHub 免费 runner 单 job 上限 6 小时，工作流里设了 360 分钟。

## A5. 下载 img

构建成功后：

1. 进入这次 run 的页面；
2. 页面底部 **Artifacts**；
3. 下载 **`sagit-custom-recovery`**；
4. 解压后应有：

```
OrangeFox-R12.0_1-sagit-custom.img
OrangeFox-R12.0_1-sagit-custom.img.md5
OrangeFox-R12.0_1-sagit-custom.img.sha256
OrangeFox-R12.0_1-sagit-custom.zip
OrangeFox-R12.0_1-sagit-custom.zip.md5
OrangeFox-R12.0_1-sagit-custom.zip.sha256
build.log
```

## A6. Actions 常见问题

### Actions 里没有这个 workflow

- `.github/workflows/build.yml` 不在仓库根目录，或上传时多了 `mi6-custom/` 一层；
- 仓库默认分支不是 `main`；
- Actions 被禁用：Settings → Actions → General → Allow all actions。

### 构建失败，没有 img

工作流里 `Collect artifacts` 和 `Upload artifacts` 用了 `if: always()`，失败也会上传 `build.log`。下载后看最后 100 行，重点找 **第一个 `FAILED:` 或 `error:`**，不是最后一行。

### 卡在 Sync OrangeFox sources

GitLab 网络抖动。重新运行一次；或在 workflow 里给 `repo sync` 增加重试。不要反复改设备树。

### 卡在 Install build dependencies

Ubuntu 软件源/PPA 临时问题。重新运行；多次失败再换本地 Ubuntu 20.04/22.04。

### Artifact 里只有 build.log

说明编译失败。看 `build.log`，常见原因见文末“常见错误速查”。

---

# 路线 B：本地 Ubuntu 22.04（或 WSL2）

## B1. 硬件和空间

最低：

- x86_64 CPU，4 核；
- 16 GB 内存（8 GB 会很容易 OOM）；
- **150 GB 空闲 SSD**（源码 60–80 GB，out 20–40 GB，ccache 另算）；
- 稳定网络（首次同步 1–3 小时）。

推荐：

- 8 核以上；
- 32 GB 内存；
- 200 GB SSD；
- 有线网络。

检查：

```bash
df -h
free -h
nproc
```

## B2. 安装 Ubuntu 22.04 / WSL2

### 有 Linux 机器/双系统

直接装 Ubuntu 22.04 LTS，确保 `/home` 所在分区有 150 GB 空闲。

### Windows + WSL2

管理员 PowerShell：

```powershell
wsl --install -d Ubuntu-22.04
```

重启，按提示创建 Linux 用户。

在 Windows 用户目录新建/编辑 `C:\Users\<你>\.wslconfig`：

```ini
[wsl2]
memory=24GB
processors=12
swap=16GB
```

然后：

```powershell
wsl --shutdown
wsl
```

> WSL2 的虚拟磁盘会随着源码增长；确保 C 盘有 150 GB 以上。源码一定放在 Linux 家目录（`~/android`），不要放 `/mnt/c/...`，否则编译极慢。

## B3. 安装依赖

在 Ubuntu/WSL 里：

```bash
sudo apt update
sudo apt install -y \
  git-core python3 git-lfs aria2 \
  zlib1g-dev openjdk-11-jdk libssl-dev libncurses5 \
  bison flex gperf libxml2-utils lz4 \
  lib32ncurses5-dev lib32z1 lib32stdc++6 zip \
  libncurses5-dev libtinfo5 \
  build-essential bc cpio
```

如果 32 位包报 “Unable to locate package”：

```bash
sudo dpkg --add-architecture i386
sudo apt update
sudo apt install -y lib32ncurses5-dev lib32z1 lib32stdc++6
```

如果仍然没有，直接用 Ubuntu 20.04 或 GitHub Actions（路线 A）。

### Python 2.7

OrangeFox 12.1 的部分脚本还需要 Python 2：

```bash
sudo apt install -y software-properties-common
sudo add-apt-repository -y ppa:deadsnakes/ppa
sudo apt update
sudo apt install -y python2.7

mkdir -p ~/bin
ln -sf /usr/bin/python2.7 ~/bin/python
ln -sf /usr/bin/python2.7 ~/bin/python2
export PATH="$HOME/bin:$PATH"
python --version   # 应显示 Python 2.7.x
```

> 不要直接把系统 `/usr/bin/python` 改成 2.7，可能破坏 Ubuntu 工具；用 `~/bin` 放在 PATH 前面最安全。

### repo

```bash
mkdir -p ~/bin
curl https://storage.googleapis.com/git-repo-downloads/repo > ~/bin/repo
chmod a+rx ~/bin/repo
export PATH="$HOME/bin:$PATH"
repo --version
```

把 PATH 写进 `~/.bashrc`，以后新终端也能用：

```bash
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
```

## B4. 同步 OrangeFox 12.1 源码

```bash
mkdir -p ~/android
cd ~/android
git clone https://gitlab.com/OrangeFox/sync.git
cd sync
./orangefox_sync.sh --branch 12.1 --path ~/android/fox_12.1
```

预计 60–80 GB、1–3 小时。中断后重新执行同一条 `orangefox_sync.sh` 命令即可续传，不要删掉 `fox_12.1` 重来。同步完检查：

```bash
ls ~/android/fox_12.1/bootable/recovery
df -h
```

## B5. 放入自定义设备树

```bash
cd ~/android/fox_12.1
mkdir -p device/xiaomi

# 官方 sagit fox_9.0 基础树
git clone --depth=1 https://gitlab.com/OrangeFox/device/sagit.git \
  -b fox_9.0 device/xiaomi/sagit

# 覆盖我们改过的设备树
cp -a /path/to/mi6-custom/device/xiaomi/sagit/. device/xiaomi/sagit/
```

把 `/path/to/mi6-custom` 换成实际路径。检查关键 flags：

```bash
grep -nE 'TW_DEFAULT_LANGUAGE|TW_DEVICE_VERSION|TW_NO_SCREEN_BLANK|TW_NO_SCREEN_TIMEOUT|TW_INCLUDE_REPACKTOOLS|TW_EXCLUDE_TWRPAPP' \
  device/xiaomi/sagit/BoardConfig.mk \
  device/xiaomi/sagit/device.mk \
  device/xiaomi/sagit/vendorsetup.sh
```

应该能看到：

```text
TW_NO_SCREEN_BLANK := true
TW_NO_SCREEN_TIMEOUT := true
TW_DEFAULT_LANGUAGE := zh_CN
TW_DEVICE_VERSION := sagit-custom
TW_INCLUDE_REPACKTOOLS := true
TW_EXCLUDE_TWRPAPP := true
```

再确认 `device.mk` 里**没有** `TW_SCREEN_BLANK_ON_BOOT := true`：

```bash
grep -n 'TW_SCREEN_BLANK_ON_BOOT' device/xiaomi/sagit/device.mk || echo "OK: no screen blank"
```

## B6. 开始编译

```bash
cd ~/android/fox_12.1

export ALLOW_MISSING_DEPENDENCIES=true
export FOX_BUILD_DEVICE=sagit
export LC_ALL=C

source build/envsetup.sh
lunch twrp_sagit-eng

mka adbd recoveryimage
```

说明：

- `lunch twrp_sagit-eng` 来自 `AndroidProducts.mk` 的 `COMMON_LUNCH_CHOICES`；
- `adbd` 必须一起编，否则 Recovery 里可能没有可用的 adbd；
- `mka` 会自动用多核；内存不足时改用 `mka -j4 adbd recoveryimage`；
- 首次 1–3 小时；增量编译通常几分钟到二十分钟。

内存不足（进程被 `Killed`）时加 swap：

```bash
sudo fallocate -l 16G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
free -h
```

## B7. 找到并校验 img

```bash
OUT=~/android/fox_12.1/out/target/product/sagit

ls -lh "$OUT"/OrangeFox-*.img
ls -lh "$OUT"/OrangeFox-*.zip
ls -lh "$OUT"/recovery.img
```

正常会有 `OrangeFox-R12.0_1-Unofficial-sagit.img` 或类似名字。复制并改名：

```bash
mkdir -p ~/sagit-out
if ls "$OUT"/OrangeFox-*.img >/dev/null 2>&1; then
  cp "$OUT"/OrangeFox-*.img ~/sagit-out/OrangeFox-R12.0_1-sagit-custom.img
else
  cp "$OUT"/recovery.img ~/sagit-out/OrangeFox-R12.0_1-sagit-custom.img
fi
cd ~/sagit-out
md5sum OrangeFox-R12.0_1-sagit-custom.img
sha256sum OrangeFox-R12.0_1-sagit-custom.img
```

检查是不是合法 Android boot image：

```bash
python3 - <<'PY'
import struct
p = "OrangeFox-R12.0_1-sagit-custom.img"
with open(p, "rb") as f:
    h = f.read(64)
print("magic:", h[:8])
print("header:", struct.unpack("<10I", h[8:48]))
PY
```

应看到：

```text
magic: b'ANDROID!'
```

检查大小（分区上限 64 MiB）：

```bash
stat -c '%n %s bytes' OrangeFox-R12.0_1-sagit-custom.img
```

只要小于 `67108864` 字节就安全；原版约 44.5 MB。

Recovery 构建使用 test-keys，不需要你再签名；小米 6 解锁 Bootloader 后 `fastboot flash recovery` 可以直接刷。**不要重新锁 BL**。

## B8. 增量编译

改完 `device.mk`、`BoardConfig.mk`、`recovery.fstab` 后，重新：

```bash
cd ~/android/fox_12.1
source build/envsetup.sh
lunch twrp_sagit-eng
mka adbd recoveryimage
```

如果构建系统没检测到改动：

```bash
rm -rf out/target/product/sagit
mka adbd recoveryimage
```

不要随便 `make clean` 整个源码树，那是几小时的代价。

---

# 路线 C：云服务器

有 Ubuntu 22.04 云服务器（8 核/32 GB/200 GB）时，步骤和路线 B 一样。注意：

- 用按量计费，构建完关机/释放；
- 源码和 out 放云盘；
- 构建完把 img 下载到本地再刷机；
- 不要买 4 GB 内存的小机器，`mka` 会 OOM。

---

# 四、刷入自定义 img

## 4.1 Windows 一键脚本

把 `OrangeFox-R12.0_1-sagit-custom.img` 放到：

```
mi6-custom\dist\OrangeFox-R12.0_1-sagit-custom.img
```

然后双击：

```
mi6-recovery\FLASH-CUSTOM.cmd
```

它会：

- 调用修好的 `Flash-OrangeFox.ps1`；
- `-AllowCustomImage` 跳过固定 MD5，只检查 `ANDROID!` 魔数；
- 自动等待 fastboot、识别 `sagit`、检查解锁；
- 刷入后重启 Recovery。

## 4.2 手动 fastboot

手机进 fastboot（关机 → 音量下 + 电源）：

```powershell
.\tools\platform-tools\fastboot.exe devices
.\tools\platform-tools\fastboot.exe getvar product
.\tools\platform-tools\fastboot.exe getvar unlocked

.\tools\platform-tools\fastboot.exe flash recovery .\OrangeFox-R12.0_1-sagit-custom.img
.\tools\platform-tools\fastboot.exe reboot recovery
```

如果 `fastboot devices` 看不到设备，先跑：

```
mi6-recovery\CHECK-FASTBOOT.cmd
```

## 4.3 第一次进入 Recovery

- 先备份 Boot/Recovery/Persist/EFS；
- 确认默认中文；
- 关于页面应显示 `sagit-custom`；
- 测试触摸、ADB、MTP、OTG、解密、刷 zip；
- 再重启系统。

---

# 五、常见错误速查

| 现象 | 原因/处理 |
|---|---|
| `repo: command not found` | `~/bin` 没进 PATH；`export PATH="$HOME/bin:$PATH"` |
| `python: command not found` | 没建 `~/bin/python` 软链；按 B3 做 |
| `ImportError: No module named ...` | `python` 指向了 Python 3；确保 `python --version` 是 2.7 |
| `UnsupportedClassVersionError` | JDK 版本不对；装 `openjdk-11-jdk`，`java -version` 确认 11 |
| `lunch: twrp_sagit-eng not found` | 设备树没放对；确认 `device/xiaomi/sagit/AndroidProducts.mk` 存在 |
| `No such file: .../prebuilt/Image.gz-dtb` | 自定义树覆盖不完整；重新 `cp -a mi6-custom/device/xiaomi/sagit/. ...` |
| `ninja: error: unknown target` | 先 `lunch` 再 `mka`；确认 `source build/envsetup.sh` 成功 |
| `Killed` | 内存不足；加 16 GB swap，或 `mka -j4` |
| `No space left on device` | 空间不足；至少 150 GB，清理旧 out |
| `FAILED: ...` 一大堆 | 看**第一个** `FAILED:`，后面都是连锁错误 |
| `recovery.img` 超过 64 MiB | 去掉 `TW_INCLUDE_REPACKTOOLS`、`TW_INCLUDE_NTFS_3G` 等可选功能，或检查是否误加了主题资源 |
| `fastboot: error: cannot load '...'` | 路径/引号不对；用绝对路径 |
| `fastboot devices` 空 | 先跑 `CHECK-FASTBOOT.cmd`；换 USB 2.0 口/线，装驱动 |
| `Flashing is not allowed` | BL 未解锁 |
| Actions 没有 artifact | 构建失败；下载 `build.log` 看第一个错误 |
| 刷完黑屏/触摸失效 | 确认 `device.mk` 没有 `TW_SCREEN_BLANK_ON_BOOT := true`；重刷 |
| 重启变回官方 Recovery | MIUI 还原；刷完立刻进 Recovery 再刷 zip，或重新 fastboot 刷 |

---

# 六、成功标准

构建成功后至少确认：

- [ ] 文件以 `ANDROID!` 开头；
- [ ] 大小 < 67,108,864 字节；
- [ ] 有 MD5/SHA256；
- [ ] `fastboot flash recovery` 成功；
- [ ] 能进 Recovery，屏幕不黑；
- [ ] 触摸正常，息屏/亮屏后仍能操作；
- [ ] 默认语言是简体中文；
- [ ] 关于页面显示 `sagit-custom`；
- [ ] ADB/MTP/OTG/备份/解密可用；
- [ ] 重启系统正常。

---

# 七、时间与空间预估

| 阶段 | 时间 | 空间 |
|---|---:|---:|
| GitHub Actions 排队 | 0–30 分钟 | — |
| 依赖安装 | 10–20 分钟 | 2 GB |
| `repo sync` | 1–2 小时 | 60–80 GB |
| 首次编译 | 30–90 分钟 | 20–40 GB |
| 增量编译 | 5–20 分钟 | 几 GB |
| 上传/下载 artifact | 5–15 分钟 | 1–2 GB |

---

# 八、下一步

如果构建失败，把以下内容发出来：

1. Actions run 链接（或 `build.log` 最后 100 行）；
2. 失败步骤名（Install / Sync / Build / Collect）；
3. 第一个 `FAILED:` 或 `error:` 的完整上下文。

如果构建成功，把 img 的 `md5sum`、大小、Recovery 版本截图/`getprop` 输出发出来，再决定要不要继续改默认主题、加工具或调整分区功能。
