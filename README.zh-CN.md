# 纸尖 · Tipwink

**一款常驻菜单栏的 macOS 光标主题应用。**

在浅色和深色背景下试用普通指针、链接手形和文字光标，再将喜欢的主题应用到桌面。

**[下载 Mac 版](https://github.com/rendeyuwei/Tipwink/releases/latest/download/Tipwink-macOS-arm64.zip)** · [产品页](https://rendeyuwei.github.io/Tipwink/zh-cn/) · [发行说明](https://github.com/rendeyuwei/Tipwink/releases/latest) · [English](README.md)

搭载 Apple 芯片的 Mac · macOS 26 或更高版本

![纸片猫、像素果冻、双色箭头和铅笔的浅色与深色预览](docs/images/cursor-preview.png)

[在浏览器里试用四套光标](https://rendeyuwei.github.io/Tipwink/zh-cn/#preview)

## 开始使用

1. 下载并解压 `Tipwink-macOS-arm64.zip`，将 `Tipwink.app` 移到「应用程序」，然后打开。
2. 选一套主题，在试用区试点按钮、预览链接手形、选字或拖动。光标大小可在 50% 至 150% 之间调整。调到 100% 时，每款光标可见图案的最长边均为 28 点。
3. 点击「应用到桌面」。应用后，调整主题、样式、品种、大小和配色会即时生效。

点击菜单栏的光标图标，可以重新打开主题库或切换主题。要换回原光标，在主题库窗口或菜单栏选择「恢复原光标」。

从 0.7.1 起，点击纸尖的菜单栏图标，选择「检查更新…」。使用 0.7.0 等没有更新源的旧版时，只需手动替换一次。先退出纸尖，解压最新安装包，再替换「应用程序」里的 Tipwink.app。[发行说明](https://github.com/rendeyuwei/Tipwink/releases/latest)

## 光标主题

| 主题 | 样式 |
| --- | --- |
| **纸片猫** | 可一键切换橘纹美短、英短蓝猫和布偶猫，点击时会眨眼。切到「纯猫」后，用耳尖定位，指向链接时抬爪。 |
| **像素果冻** | 葡萄紫的像素光标，配薄荷绿点缀。 |
| **双色箭头** | 默认亮粉填充、深莓紫描边，两种颜色可以分别调整。 |
| **铅笔** | 琥珀色短铅笔，点击落点在笔尖。 |

## 兼容性

桌面主题作用于 macOS 的系统光标。部分应用和系统界面会显示自己的光标。

macOS 自定义指针颜色会覆盖桌面主题。如果纸尖显示「重设后应用…」，点开后在「显示」设置的「指针」一栏选择「重设颜色」，再返回纸尖即可应用选中的主题。[Apple 指针设置指南](https://support.apple.com/zh-cn/guide/mac-help/mchlp2920/mac)

下载包使用 Developer ID 签名，并通过 Apple 公证。

## 问题与反馈

如果遇到光标问题，请附上 macOS 版本、纸尖版本、选中的主题，以及问题出现的应用或界面。[提交问题或建议](https://github.com/rendeyuwei/Tipwink/issues)

## 从源码构建

用 Xcode 26 或更新版本打开 `Tipwink.xcodeproj`，选择 **Tipwink** 方案和 **My Mac**，然后运行。[Xcode 工程](Tipwink.xcodeproj) · [发布与更新指南](docs/updates.md)

## 致谢

纸尖的光标由代码绘制。主题库和试用区参考了 MaCursor 和 CursorMagic。[MaCursor](https://writronic.com/macursor/) · [CursorMagic](https://pocketgiant.co/software/cursormagic/)
