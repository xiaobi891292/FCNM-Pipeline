<div align="center">

# FCNM-Pipeline

**Coordinate-based Functional Connectivity Network Mapping**

基于 MATLAB + SPM12 + DPABI 的功能连接网络映射（FCNM）分析流程

![MATLAB](https://img.shields.io/badge/MATLAB-R2018b%2B-orange)
![SPM](https://img.shields.io/badge/SPM-12-blue)
![DPABI](https://img.shields.io/badge/DPABI-最新版-green)
![Platform](https://img.shields.io/badge/Platform-Windows-lightgrey)

</div>

---

## 📖 简介

将 meta 分析纳入文献报告的脑坐标（MNI 空间）转化为 ROI 小球，按研究合并为种子 mask，在健康被试的静息态 fMRI 数据上计算种子点功能连接（zFC），最后通过单样本 t 检验生成**每篇研究对应的共变网络图谱**。

> 核心思想：一个脑区的功能连接模式即其"网络指纹"。用一组文献坐标反推它们在网络空间中的位置，可用于后续的定位、分类或效应量分析。

## 🔄 流程总览

```mermaid
flowchart LR
    A[纳入文献 PDF<br/>P01Li2017.pdf] --> B[自动生成<br/>Excel 坐标表]
    B --> C[手动填入<br/>MNI 坐标 + ROI 名]
    C --> D[ROI_ball_gen<br/>生成 4mm 小球]
    D --> E[SPM imcalc<br/>合并为种子 mask]
    E --> F[DPABI / DPARSF<br/>批量计算 zFC]
    F --> G[SPM 批处理<br/>单样本 t 检验]
    G --> H[网络图谱<br/>spmT 统计图]
```

## 📁 仓库内容

| 文件 | 说明 |
| --- | --- |
| `Coordinate_network_mapping_main_codes.m` | 主流程脚本（对应下文第 1~5 步） |
| `ROI_ball_gen.m` | 根据坐标生成二值小球 ROI mask 的函数 |
| `BrainMask_mm.nii` | 参考图像：定义分辨率与统计掩膜 |
| `BNA_MPM_thr25_1.25mm.nii` | Brainnetome Atlas 概率图谱（阈值 0.25，1.25 mm） |
| `BNA_mask_3m.nii` | Brainnetome Atlas 3 mm 掩膜 |

## 🔧 环境依赖

| 依赖 | 说明 |
| --- | --- |
| MATLAB | 建议 R2018b 及以上（用到 `xlsread`/`xlswrite`） |
| [SPM12](https://www.fil.ion.ucl.ac.uk/spm/) | 小球合并、单样本 t 检验批处理 |
| [DPABI / DPARSF](http://rfmri.org/dpabi) | 批量计算种子点功能连接 |

## 🚀 使用步骤

### ⚠️ 第 0 步：修改路径（运行前必做）

脚本中的路径为原作者本机路径，**务必先全部替换为自己的目录**：

| 脚本位置 | 变量 / 内容 | 说明 |
| --- | --- | --- |
| 第 2 步 | `path` | 项目主文件夹路径（如 `D:\FCNM`） |
| 第 4 步 | `Reference_image_path` | 存放 `BrainMask_mm.nii` 的路径 |
| 第 5 步 | `working_directory` | 所有被试数据的总文件夹 |
| 第 5 步 | `load('...\dpabi.mat')` | DPABI 参数文件路径 |
| 第 5 步 | `masking.em` | 单样本 t 检验掩膜（`BrainMask_mm.nii`）路径 |

> 建议所有路径使用**纯英文、不含空格**，避免 DPABI/SPM 报错。

### 第 1 步：添加路径

将 **SPM12**、**DPABI** 和本仓库（含 `ROI_ball_gen.m`）加入 MATLAB 路径，清除环境变量（脚本开头的 `clear, clc`）。

### 第 2 步：准备纳入文献

1. 建议提前下载所有纳入研究的 PDF，命名规则：**`P + 编号 + 作者 + 发表年份`**，例如 `P01Li2017.pdf`；
2. 运行脚本后，程序会在主文件夹下自动创建 `Articles_Included` 文件夹，将 PDF 放入其中；
3. 缺失的文献可随意创建一个占位 PDF（此处仅读取文件名信息，不读内容）。

### 第 3 步：填写坐标表

程序会在 `Articles_Included_Excel` 下为每篇文献自动生成同名 `.xlsx` 表格，按以下规则手动填写（每个 ROI 一行）：

| 列 | 内容 | 示例 |
| --- | --- | --- |
| A / B / C | ROI 的 MNI 坐标 X / Y / Z | `-45` / `20` / `28` |
| D | ROI 名称（下拉自动填充 `P01Li2017_ROI01`、`_ROI02`…） | `P01Li2017_ROI01` |

### 第 4 步：生成 ROI 小球并合并

- 按坐标为每篇研究逐一生成半径 **4 mm** 的二值小球（分辨率与 `BrainMask_mm.nii` 一致），输出到 `4mm_Seeds_Excel\<研究名>\`；
- 用 SPM `imcalc` 将同一研究的所有小球求和合并为 `*_Seeds.nii` 种子 mask。

> 💡 更换小球半径时：修改 `ROI_ball_gen` 的第 4 个参数，并把输出文件夹名（如 `4mm_Seeds_Excel`）与后续引用同步改掉。

### 第 5 步：计算功能连接并统计

1. **先在 DPABI 图形界面中设置好参数并保存为 `dpabi.mat`**（只需设置一次，脚本循环中会自动加载调用）；
2. 脚本逐篇调用 `DPARSFA_run`，对种子 mask 计算全脑 zFC，并把结果图移动到 `zFC_<研究名>` 文件夹；
3. 随后用 SPM 批处理（factorial design → estimate → contrast `onesample`，权重 1）对每篇研究的 zFC 图做**单样本 t 检验**（显式掩膜 `BrainMask_mm.nii`），得到 `spmT` 统计图。

## 🗂️ 输出结果结构

```
4mm_Seeds_Excel/
└── P01Li2017/                     # 每篇纳入研究一个文件夹
    ├── P01Li2017_ROI01.nii …      # 单个 ROI 小球（运行后移入 ROI_Seeds）
    ├── ROI_Seeds/
    │   ├── P01Li2017_ROI01.nii …  # 单个 ROI 小球
    │   ├── P01Li2017_Seeds.nii    # 合并后的种子 mask
    │   └── P*                     # 各被试的种子 mask（DPABI 自动生成）
    ├── zFC_P01Li2017/
    │   └── zFC*                   # 每个被试的 zFC 图
    └── onesample_P01Li2017/
        ├── SPM.mat                # 统计模型
        └── spmT_0001 …            # 单样本 t 检验结果（最终网络图谱）
```

## ❓ 常见问题（FAQ）

<details>
<summary><b>新版 MATLAB 提示 xlsread/xlswrite 已弃用？</b></summary>

仍可正常使用（会有警告）；如需彻底消除，可将 `xlsread` 改为 `readmatrix`、`xlswrite` 改为 `writecell`，注意返回值结构略有差异。
</details>

<details>
<summary><b>坐标的左右方向（L/R）需要自己转换吗？</b></summary>

不需要。`ROI_ball_gen` 内部会对 X 坐标取反（兼容 MRIcron 等软件的坐标惯例），直接填入文献报告的 MNI 坐标即可。
</details>

<details>
<summary><b>想用别的半径或别的参考图像？</b></summary>

修改第 4 步中 `ROI_ball_gen(coord, ROIs, ref, radius)` 的 `radius` 与 `ref`，并同步修改输出文件夹名。`ROI_ball_gen` 单独调用时若省略后两个参数，默认使用 DPABI 自带 3 mm brainmask、半径 9 mm。
</details>

<details>
<summary><b>被试图像分辨率必须和参考图像一致吗？</b></summary>

是。生成小球的参考图像分辨率需与 DPABI 分析的所有被试数据分辨率一致（脚本默认使用 `BrainMask_mm.nii`）。
</details>

## ⚠️ 其他注意事项

- `Articles_Included` 中的文件名即研究 ID，请保持 `P + 编号 + 作者 + 年份` 格式，避免中文与空格；
- DPABI 运行后临时生成的 `Masks`、`Results` 文件夹会在结果复制完成后被脚本自动删除；
- 最终网络图谱的显示阈值化、多重比较校正需在结果层面另行进行（本流程只产出 `spmT` 统计图）。

## 📚 参考文献 / 致谢

- **SPM12**: Friston KJ, et al. *Statistical parametric mapping*. London: Wellcome Trust Centre for Neuroimaging.
- **DPABI/DPARSF**: Yan CG, Wang XD, Zuo XN, Zang YF. DPABI: Data Processing & Analysis for (Resting-State) Brain Imaging. *Neuroinformatics*, 2016.
- **Brainnetome Atlas**: Fan L, et al. The Human Brainnetome Atlas: A New Brain Atlas Based on Connectional Architecture. *Cerebral Cortex*, 2016.

## License

仅供科研交流使用。若使用了本流程，请在论文方法部分说明并引用上述工具文献。
