# sagit-custom · 小米 6 自己的 OrangeFox Recovery

这是基于 OrangeFox `fox_12.1` 和 sagit 设备树改出来的**自定义 Recovery 源码工程**。

> **当前状态：源码已改好，CI 已配置；还没有编译出 img。**
> 这台 Windows 机器没有 Linux / WSL / Docker，也没有管理员权限，无法本地跑 60–80 GB 的 Android 构建。下一步是在 GitHub Actions（或任意 Ubuntu 22.04）跑一次构建，产出 `OrangeFox-R12.0_1-sagit-custom.img`。
>
> **详细步骤见 [BUILD-GUIDE.md](BUILD-GUIDE.md)**：包含 GitHub Actions、Ubuntu、WSL2 三条路线，以及常见错误表。

---

## 一、改了什么

| 改动 | 文件 | 目的 |
|---|---|---|
| 删除 `TW_SCREEN_BLANK_ON_BOOT` | `device.mk` | 修复小米 6 息屏唤醒后触摸控制器不上报事件的问题 |
| 强制 `TW_NO_SCREEN_BLANK` / `TW_NO_SCREEN_TIMEOUT` | `BoardConfig.mk`、`device.mk` | Recovery 内屏幕常亮，避免触摸失效 |
| 默认简体中文 | `vendorsetup.sh`、`BoardConfig.mk`、`device.mk` | 进入 Recovery 默认中文 |
| 默认时区 `CST-8` | `vendorsetup.sh` | 上海时区，无夏令时 |
| 自定义版本标识 `sagit-custom` | `BoardConfig.mk`、`device.mk` | Recovery 界面显示自己的构建名 |
| 加入 `TW_INCLUDE_REPACKTOOLS` | `BoardConfig.mk`、`device.mk` | 支持 boot/recovery image 解包、重打包 |
| 排除 TWRP App | `BoardConfig.mk`、`device.mk` | 不再提示安装 TWRP App |
| 删除 microSD 条目 | `recovery.fstab` | 小米 6 没有 microSD 卡槽，避免 UI 出现无效存储 |
| 保留 NTFS/exFAT/FBE/ADB/MTP/fastbootd | `device.mk`、`BoardConfig.mk` | 保持原有全功能 |

维护者标识改成 `sagit-custom`，不再使用原作者的 `ZiLing_Fox`；原设备树和 OrangeFox 的版权/许可仍保留。

---

## 二、最省事：GitHub Actions 云构建

不需要本地 Linux。

1. 登录 GitHub，新建一个空仓库（public/private 都可以）。
2. 把本目录 `mi6-custom` 里的**全部内容**上传到仓库根目录（包括 `.github` 文件夹）。
   - 网页上传：Add file → Upload files → 把 `device`、`.github`、`build.sh`、`README.md` 一起拖进去；
   - 或者用 git：
     ```bash
     cd mi6-custom
     git init
     git add .
     git commit -m "sagit custom recovery"
     git branch -M main
     git remote add origin https://github.com/<你的用户名>/<仓库名>.git
     git push -u origin main
     ```
3. 打开仓库 **Actions** → 允许 workflows → 选择 **Build sagit custom recovery** → **Run workflow**。
4. 等 1–3 小时（首次同步源码较久）。
5. 在本次 run 的 **Artifacts** 下载 `sagit-custom-recovery`，里面会有：
   - `OrangeFox-R12.0_1-sagit-custom.img`
   - `OrangeFox-R12.0_1-sagit-custom.zip`
   - `.md5` / `.sha256`
   - `build.log`

如果构建失败，把 `build.log` 最后 100 行发出来，按报错修设备树/flags。

---

## 三、本地 Ubuntu 22.04 构建

```bash
# 1) 同步 OrangeFox 12.1 源码
git clone https://gitlab.com/OrangeFox/sync.git
cd sync
./orangefox_sync.sh --branch 12.1 --path ~/fox_12.1

# 2) 回到本工程，编译
cd /path/to/mi6-custom
chmod +x build.sh
./build.sh ~/fox_12.1
```

产物在 `mi6-custom/dist/`。

依赖安装、Python 2.7、repo 等细节见 `build.sh` 顶部注释和 OrangeFox 官方文档。Ubuntu 22.04 默认没有 python2.7，`build.sh` 只做检查，不替你装依赖；按 OrangeFox 文档或本工程 CI 的 `Install build dependencies` 步骤装。

---

## 四、刷入自定义镜像

构建出 `OrangeFox-R12.0_1-sagit-custom.img` 后：

```powershell
# 手机进 fastboot
.\tools\platform-tools\fastboot.exe flash recovery .\OrangeFox-R12.0_1-sagit-custom.img
.\tools\platform-tools\fastboot.exe reboot recovery
```

或者把镜像放到 `mi6-recovery\..\mi6-custom\dist\`，双击：

```
mi6-recovery\FLASH-CUSTOM.cmd
```

它会调用修好的刷机脚本，使用 `-AllowCustomImage` 跳过固定 MD5，只检查 `ANDROID!` 魔数，并自动识别 fastboot。自定义镜像不要套用原版 OrangeFox 的固定校验值。

---

## 五、上机测试清单

第一次刷入后至少确认：

- [ ] 能正常进入 Recovery，屏幕不黑
- [ ] 触摸正常，息屏/亮屏后仍能操作
- [ ] 默认语言是简体中文
- [ ] 关于页面显示 `sagit-custom`
- [ ] ADB：`adb devices` 显示 recovery，`adb shell` 可用
- [ ] MTP 能挂载内部存储
- [ ] USB OTG 能读 U 盘
- [ ] 备份 Boot / Recovery / Persist / EFS 成功
- [ ] 能解密 MIUI 的 `/data`（如果失败，记录 ROM 版本）
- [ ] 能刷入一个测试 zip
- [ ] 重启系统正常

如果某一项失败，保留 `recovery.log`、`dmesg`，再改源码。

---

## 六、已知风险

- 这是**未编译、未上机验证**的源码改动；第一次构建可能因为 OrangeFox 版本/flag 变化失败。
- `TW_DEVICE_VERSION`、`TW_DEFAULT_LANGUAGE`、`TW_INCLUDE_REPACKTOOLS`、`TW_EXCLUDE_TWRPAPP` 是 TWRP/OrangeFox 常见 flag，但不同 R12 小版本可能有差异；以构建日志为准。
- 小米 6 的 keymaster 3.0 对 Android 12+ FBE 的兼容性限制仍然存在，源码改不了硬件。
- 改内核/驱动属于高风险操作；本工程只改 Recovery 配置，没有改内核二进制。

---

## 七、目录结构

```
mi6-custom/
├─ .github/workflows/build.yml   # GitHub Actions 云构建
├─ build.sh                      # Ubuntu 本地构建
├─ device/xiaomi/sagit/          # 设备树（含预编译内核、recovery root、fstab）
│  ├─ BoardConfig.mk
│  ├─ device.mk
│  ├─ recovery.fstab
│  ├─ vendorsetup.sh
│  ├─ prebuilt/Image.gz-dtb
│  └─ recovery/root/...
└─ README.md
```

## 八、来源与许可

- 基线：<https://github.com/KextNor/orangefox-sagit>（OrangeFox R12.0_1 / fox_12.1）
- OrangeFox：GPLv3，源码见 <https://gitlab.com/OrangeFox>
- 本工程保留原版权头；再分发请遵守 GPLv3，并提供源码。
