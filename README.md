# 工程制图学习教练（精简版）

这是一个面向生物工程等非机械类专业学生的 Codex 技能。精简版专注于
**二维工程制图分步解答和精确标注图生成**，适合手绘考试和习题集练习。

## 功能

- 默认直接提供“先判断 + 详细分步解答”。
- 生成辅助线、投影线、隐藏线和参考答案图。
- 支持三视图、切割体、轴测图、组合体和剖视图。
- 保留六章基础制图范围。
- 自动查找 FreeCAD 的 Python 运行环境。

## 不包含

- 三维建模。
- FCStd、STEP、STL 或旋转查看页面。
- 学习记录、错题清单和复习计划。

## 安装

使用 `$skill-installer`，从本仓库安装：

```text
使用 $skill-installer，从 GitHub 仓库“用户名/仓库名”的
skills/bio-engineering-drawing-coach-lite 路径安装技能。
```

也可以把以下目录复制到：

```text
%USERPROFILE%\.codex\skills\
```

```text
skills/bio-engineering-drawing-coach-lite
```

然后重新打开 Codex。

## 环境要求

- Windows。
- Codex。
- FreeCAD，用于提供 Python 和 matplotlib 绘图环境。

脚本会自动查找 FreeCAD。无法自动查找时，可以设置：

```powershell
$env:FREECAD_PYTHON = "D:\Apps\FreeCAD\bin\python.exe"
```

## 使用示例

```text
使用 $bio-engineering-drawing-coach-lite，详细解答第3-4题，
并提供二维分步作图图片。
```
