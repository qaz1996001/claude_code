# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 目錄用途

此目錄是 **CLAUDE.md 模板管理中心**，基於 Boris Cherny（Claude Code 核心開發者）的 13 條開發心法設計。

---

## 📋 模板系統 v2.0

### 核心檔案

| 檔案 | 用途 |
|------|------|
| `CLAUDE_TEMPLATE.md` | **標準模板 v2.0** - 8 章節精簡結構 |
| `CLAUDE_TEMPLATE_GUIDE.md` | **使用指南 v2.0** - Boris 理念與最佳實踐 |

### 設計原則（Boris Cherny）

| 原則 | 說明 |
|------|------|
| 🎯 **驗證優先** | 給 Claude 驗證工作成果的方式（品質提升 2-3 倍）|
| 📝 **活文件** | 持續更新，記錄 Claude 的錯誤行為 |
| ✂️ **保持精簡** | 建議 ≤ 3,000 tokens（Boris 團隊僅 2,500）|

---

## 📊 模板結構（v2.0）

### 必填章節（4 個）
```
1. Project Overview       ← 專案基本資訊
2. Development Commands   ← 開發指令
3. Verification Commands  ← 驗證指令 ⭐ 最重要
4. Anti-Patterns         ← 錯誤紀錄（活文件）
```

### 選填章節（4 個）
```
5. Architecture           ← 架構說明
6. Claude Code Integration← 斜線命令、Hooks、權限
7. Error Handling         ← 錯誤處理
8. References             ← 參考文件
```

### 與 v1.0 的差異

| v1.0（11 章節） | v2.0（8 章節） | 變化 |
|----------------|----------------|------|
| Quality Gates | → Verification Commands | 升級為核心 |
| Important Notes | → Anti-Patterns & Learnings | 升級為活文件 |
| Code Conventions | 移除 | 只記錄違規 |
| Common Patterns | 移除 | 太冗長 |
| Git Workflow | → Development Commands | 合併 |
| Testing Strategy | → Verification | 合併 |
| Project Status | 移除 | 變化太快 |
| — | **Claude Code Integration** | ⭐ 新增 |

---

## 🔧 使用方式

### 為新專案建立 CLAUDE.md

1. 複製 `CLAUDE_TEMPLATE.md` 到專案根目錄
2. 重新命名為 `CLAUDE.md`
3. 填寫 4 個必填章節
4. 根據需要新增選填章節
5. **重要**: 每次 Claude 犯錯時更新 Anti-Patterns

### 收集所有專案的 CLAUDE.md

```powershell
.\copy_claude_md.ps1
```

---

## 🎯 Boris 最重要的建議

> "給 Claude 驗證工作成果的方式，可提升輸出品質 2-3 倍"
> — Boris Cherny

**Verification Commands 章節是關鍵**：
```bash
# 每次修改後，Claude 必須執行：
uv run pytest              # 測試
uvx ty check src/          # 型別檢查
uvx ruff check src/ --fix  # Lint
```

---

## 📝 活文件維護

### 更新時機

| 情境 | 動作 |
|------|------|
| Claude 產生錯誤輸出 | 立即新增到 Anti-Patterns |
| PR 審查發現問題 | @.claude 標籤自動更新 |
| 每週審視 | 精簡過時記錄 |

### Token 建議

| 版本 | Token 數 | 適用 |
|------|----------|------|
| 最小版 | ≤ 1,500 | 小型專案 |
| 標準版 | ≤ 2,500 | Boris 團隊標準 |
| 完整版 | ≤ 3,000 | 大型專案 |

---

## 📁 備份檔案

此目錄還包含從各專案收集的 CLAUDE.md 備份：

| 命名模式 | 範例 |
|----------|------|
| `{parent1}_{parent2}_CLAUDE.md` | `brain-parcellation_pipelinecore_CLAUDE.md` |

---

## 📚 參考來源

- [How Boris Uses Claude Code](https://howborisusesclaudecode.com/)
- [13 Expert Techniques](https://tenten.co/learning/claude-code-13-tips-by-boris-cherny/)
- [Boris Cherny's Workflow](https://karozieminski.substack.com/p/boris-cherny-claude-code-workflow)

---

**最後更新**: 2025-02-02
