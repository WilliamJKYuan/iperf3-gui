# iPerf3 GUI for macOS

使用 SwiftUI 和 AppKit 编写的 macOS 网络测速工具。每个原生标签页独立运行一个外部 iperf3 进程，可同时进行多组测试。

## 构建与运行

需要 macOS 13 或更新版本、Xcode 命令行工具和 iperf3。

```sh
brew install iperf3
sh build.sh
open "iPerf3 GUI.app"
```

应用会在 Homebrew 和 MacPorts 的常用路径查找 iperf3，也可以通过“选择程序”指定可执行文件。

## 使用

1. 在一台设备上选择服务端，设置端口并启动监听。仅在可信网络中开放监听。
2. 在另一台设备上选择客户端，填写服务端地址和相同端口，开始测速。
3. 使用 ⌘T 新建标签页。并行运行多个服务端时，请使用不同的监听端口或地址。

支持 TCP、UDP、反向测速、并发流、绑定本地 IPv4 或 IPv6 地址及复制日志。

[iperf3 项目与文档](https://software.es.net/iperf/)
