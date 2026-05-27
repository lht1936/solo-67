# Kernel Panic Analyzer

一个 macOS 应用，用于分析 `/Library/Logs/DiagnosticReports/` 目录下的内核 panic 日志文件，按驱动程序或进程归类，并标记重复出现的问题。

## 功能特性

- 📊 **自动扫描**：自动检测并解析 `/Library/Logs/DiagnosticReports/` 下的 panic 文件
- 🗂️ **多维度归类**：
  - 按驱动程序（Driver）归类
  - 按进程（Process）归类
  - 按内核扩展（Kext）归类
- 🔍 **重复问题检测**：自动标记重复出现的 panic 问题
- 📈 **时间线视图**：可视化展示 panic 发生的时间分布
- 🔎 **搜索过滤**：支持按文件名、进程名、驱动名搜索
- 📝 **详细信息**：展示完整的 panic 详情，包括：
  - 崩溃进程和线程
  - 内核版本和操作系统版本
  - 回溯（Backtrace）信息
  - 涉及的内核扩展
  - 已加载的内核扩展列表

## 系统要求

- macOS 14.0 (Sonoma) 或更高版本
- Xcode 15.0 或更高版本
- Swift 5.9 或更高版本

## 使用方法

### 在 Xcode 中运行

1. 双击 `PanicAnalyzer.xcodeproj` 在 Xcode 中打开项目
2. 选择 `PanicAnalyzer` scheme
3. 点击运行按钮（或按 `Cmd + R`）

### 目录结构

```
PanicAnalyzer/
├── PanicAnalyzer.xcodeproj/     # Xcode 项目文件
├── Package.swift                # Swift Package 配置
└── PanicAnalyzer/               # 源代码目录
    ├── PanicAnalyzerApp.swift   # 应用入口
    ├── Models/
    │   └── PanicReport.swift    # 数据模型
    ├── Services/
    │   ├── PanicParser.swift    # Panic 文件解析器
    │   └── PanicStore.swift     # 数据存储和归类逻辑
    └── Views/
        ├── ContentView.swift         # 主界面
        ├── ReportDetailView.swift    # 报告详情视图
        └── GroupDetailView.swift     # 归类详情视图
```

## 核心实现

### Panic 文件解析

解析器使用正则表达式提取 panic 文件中的关键信息：
- 日期和时间
- 内核版本和 OS 版本
- 崩溃的任务和线程
- 回溯信息
- 内核扩展
- 已加载的 kexts

### 归类逻辑

- **按驱动归类**：根据回溯中涉及的内核扩展分组
- **按进程归类**：根据崩溃的进程名分组
- **按 Kext 归类**：根据报告时已加载的内核扩展分组

### 重复检测

通过生成 panic 签名（结合内核扩展和回溯帧）来识别重复出现的问题。

## 注意事项

- 应用需要读取 `/Library/Logs/DiagnosticReports/` 目录的权限
- 首次运行时可能需要在"系统设置"中授予完全磁盘访问权限
- 如果系统从未发生过内核 panic，应用会显示空状态
