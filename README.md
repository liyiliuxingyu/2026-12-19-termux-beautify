# Termux 一键美化脚本

在 Android 手机的 Termux 里运行的一套整合脚本：修复常见的 `apt` / 存储问题，并配置 zsh、Oh My Zsh、Starship、编程字体和配色。

## 一键功能

- 修复 `CANNOT LINK EXECUTABLE "apt": library "liblz4.so.1" not found`：自动补符号链接，缺失 `liblz4.so` 时用脚本内置数据恢复
- 安装 `termux-am`，修复 `termux-setup-storage` 的 `am broadcast ... Aborted`，并补建 `~/storage` 快捷方式
- 安装 zsh、Oh My Zsh（GitHub 失败自动换 Gitee 镜像）、Starship、zsh-autosuggestions、zsh-syntax-highlighting、eza、bat、fzf、zoxide、fastfetch
- 安装 JetBrains Mono Nerd Font Mono 到 `~/.termux/font.ttf`
- Catppuccin Mocha 暗色配色、Termux 附加按键栏、Starship 提示符、常用 alias
- 覆盖前自动备份原配置到 `~/.termux-beautify-backup/`

## 使用

把 `termux-beautify.sh` 下载到 Termux 里执行：

```bash
bash termux-beautify.sh
```

首次运行会比较慢（需要 `pkg update` 并安装组件）。如果 `pkg update` 不通，先在 Termux 执行 `termux-change-repo` 切换国内镜像。

字体下载顺序：脚本同机服务 → 本仓库的 `assets/JetBrainsMonoNerdFontMono-Regular.ttf` → Nerd Fonts GitHub Release。前两个都不可用时不影响其他步骤。

完成后把 Termux 从后台完全划掉再重新打开即可看到效果。

## 仓库结构

```text
termux-beautify.sh                     # 最终可直接运行的脚本（已内嵌 liblz4.so）
src/termux-beautify.template.sh        # 模板源码（liblz4 占位符）
build.sh                               # 重新生成 termux-beautify.sh
assets/JetBrainsMonoNerdFontMono-Regular.ttf
assets/liblz4.so                       # Termux liblz4 1.11.1 (aarch64)
assets/liblz4_1.11.1_aarch64.deb       # Termux 官方包
```

重新生成：

```bash
bash build.sh
```

## 第三方组件

- JetBrains Mono Nerd Font Mono：来自 [Nerd Fonts v3.5.1](https://github.com/ryanoasis/nerd-fonts/releases/tag/v3.5.1)，JetBrains Mono 使用 SIL Open Font License 1.1
- liblz4 1.11.1：来自 Termux 官方源 `packages.termux.dev`，BSD-2-Clause
- Catppuccin Mocha 配色：[catppuccin/catppuccin](https://github.com/catppuccin/catppuccin)，MIT
