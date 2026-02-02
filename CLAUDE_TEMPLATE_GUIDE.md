# CLAUDE.md 模板使用指南 v2.0

基於 Boris Cherny（Claude Code 核心開發者）13 條開發心法

---

## 核心理念

### 🎯 Boris 最重要的建議：驗證反饋循環

> "給 Claude 驗證工作成果的方式，可提升輸出品質 2-3 倍"
> — Boris Cherny, Claude Code 核心開發者

**這意味著**:
- CLAUDE.md 不只是「告訴 Claude 怎麼做」
- 更重要的是「讓 Claude 驗證做得對不對」
- 每次修改後，Claude 應該執行測試、型別檢查、lint、建置

### 📝 CLAUDE.md 是活文件

Boris 團隊的做法：
- 每週更新多次
- Claude 犯錯時立即新增記錄
- PR 審查時使用 @.claude 標籤更新
- 定期精簡過時內容

### ✂️ 保持精簡

- Boris 團隊的 CLAUDE.md 僅 **2,500 tokens**
- 建議上限：**3,000 tokens**
- 過長的文件反而降低效果

---

## 章節說明

### 必填章節（4 個）

#### 1️⃣ Project Overview

**目的**: 讓 Claude 快速理解專案

```markdown
## Project Overview

**專案名稱**: Medical Image Viewer
**用途**: 用於查看和標註醫學影像的桌面應用程式
**技術棧**: Python 3.11, PySide6, SimpleITK
```

**精簡原則**: ≤ 200 tokens，只寫最關鍵的資訊

---

#### 2️⃣ Development Commands

**目的**: Claude 需要知道如何執行開發相關指令

```markdown
## Development Commands

### 環境設定
```bash
uv sync                    # 安裝依賴
uv run python main.py      # 執行應用
```

### Git 工作流
```bash
git checkout -b feature/[name]
git commit -m "feat(scope): description"
```
```

**包含內容**:
- 安裝依賴指令
- 執行應用指令
- Git 分支/提交規範

---

#### 3️⃣ Verification Commands ⭐ 最重要

**目的**: 給 Claude 驗證工作成果的方式

```markdown
## Verification Commands

**🎯 核心原則**: 每次修改後，Claude 必須執行驗證

### 必執行驗證
```bash
uv run pytest                    # 測試
uvx ty check src/                # 型別檢查
uvx ruff check src/ --fix        # Lint
uvx ruff format src/             # 格式化
```

### 驗證清單
- [ ] 測試通過
- [ ] 無型別錯誤
- [ ] Lint 無警告
- [ ] 建置成功
```

**為什麼最重要**:
- 這是 Boris 強調的第一要點
- 有驗證循環的輸出品質提升 2-3 倍
- Claude 會自動修正錯誤

---

#### 4️⃣ Anti-Patterns & Learnings

**目的**: 記錄 Claude 的錯誤行為，避免重複

```markdown
## Anti-Patterns & Learnings

**📝 活文件規則**: Claude 犯錯時立即新增記錄

### 錯誤行為紀錄
| 日期 | ❌ 錯誤行為 | ✅ 正確做法 |
|------|------------|------------|
| 2025-02-01 | 使用 `pip install` | 改用 `uv add` |
| 2025-02-02 | 直接在 main 分支開發 | 建立 feature branch |

### 禁止事項
- ❌ 使用 pip（改用 uv）
- ❌ 直接修改 main 分支
- ❌ 跳過測試驗證
```

**更新時機**:
- Claude 產生錯誤輸出時 → 立即新增
- PR 審查發現問題時 → @.claude 標籤更新
- 每週審視 → 精簡過時記錄

---

### 選填章節（4 個）

#### 5️⃣ Architecture

**何時填寫**: 中大型專案、多模組專案

```markdown
## Architecture

### 架構概覽
```
┌─────────────────┐
│   API Layer     │  ← HTTP 處理
├─────────────────┤
│   Service Layer │  ← 業務邏輯
├─────────────────┤
│   Data Layer    │  ← 資料存取
└─────────────────┘
```

### 核心模組
| 目錄 | 用途 |
|------|------|
| `src/api/` | REST API 端點 |
| `src/services/` | 業務邏輯 |
```

---

#### 6️⃣ Claude Code Integration

**何時填寫**: 使用進階 Claude Code 功能時

```markdown
## Claude Code Integration

### 斜線命令 (.claude/commands/)
| 命令 | 用途 |
|------|------|
| `/commit-push-pr` | 提交、推送、建立 PR |
| `/new-component` | 建立新元件 |

### Hooks 設定
```json
{
  "hooks": {
    "PostToolUse": ["prettier --write", "eslint --fix"]
  }
}
```

### 權限白名單
```bash
# via /permissions
bun run build:*
bun run test:*
```
```

---

#### 7️⃣ Error Handling

**何時填寫**: 有複雜錯誤處理需求時

```markdown
## Error Handling

### 例外類別
```
ServiceError (base)
├── NotFoundError    → 資源不存在
├── ValidationError  → 驗證失敗
└── AuthError        → 認證失敗
```

### 常見錯誤
| 錯誤 | 原因 | 解決 |
|------|------|------|
| `ConnectionError` | DB 未啟動 | `docker-compose up -d` |
```

---

#### 8️⃣ References

**何時填寫**: 有額外文件需要參考時

```markdown
## References

| 文件 | 說明 |
|------|------|
| `README.md` | 專案總覽 |
| `docs/API.md` | API 文件 |
```

---

## 專案類型快速指南

### Python 後端（FastAPI/Django）
```
必填: Overview, Commands, Verification, Anti-Patterns
選填: Architecture, Error Handling
```

### 前端（React/Vue）
```
必填: Overview, Commands, Verification, Anti-Patterns
選填: Claude Code Integration（斜線命令）
```

### 醫學影像/ML 管線
```
必填: Overview, Commands, Verification, Anti-Patterns
選填: Architecture, Error Handling
```

### 小型工具/腳本
```
必填: Overview, Commands, Verification, Anti-Patterns
（僅 4 個必填章節即可）
```

---

## Token 計算指南

| 模板版本 | Token 數 | 適用情境 |
|----------|----------|----------|
| 最小版 | ≤ 1,500 | 小型專案、腳本 |
| 標準版 | ≤ 2,500 | 一般專案（Boris 團隊標準）|
| 完整版 | ≤ 3,000 | 大型專案、多人協作 |

**精簡技巧**:
- 移除顯而易見的說明
- 使用表格代替長段落
- 定期清理過時內容
- 只記錄「例外」而非「常規」

---

## 活文件維護流程

### 更新時機

| 情境 | 動作 |
|------|------|
| Claude 產生錯誤輸出 | 立即新增到 Anti-Patterns |
| PR 審查發現問題 | @.claude 標籤自動更新 |
| 每週團隊會議 | 審視並精簡過時內容 |
| 專案架構變更 | 更新 Architecture 章節 |

### 版本控制

```bash
# CLAUDE.md 應納入 git 追蹤
git add CLAUDE.md
git commit -m "docs: update anti-patterns for [issue]"
```

### 團隊協作

- 所有人都可以更新
- 使用 PR 審查重大變更
- 定期同步團隊成員的學習

---

## 常見錯誤

### ❌ 過於詳盡

```markdown
# 錯誤示範
## Code Conventions
### 命名規則
- 變數使用 snake_case
- 函數使用 snake_case
- 類別使用 PascalCase
- 常數使用 UPPER_SNAKE_CASE
- 私有方法使用 _leading_underscore
...（洋洋灑灑 500 tokens）
```

```markdown
# 正確做法
## Anti-Patterns & Learnings
| 日期 | ❌ 錯誤 | ✅ 正確 |
|------|--------|--------|
| 2025-02-01 | 變數用 camelCase | 改用 snake_case |
```

**原則**: 只記錄「違規」，不記錄「常規」

### ❌ 缺少驗證指令

```markdown
# 錯誤示範
## Development Commands
```bash
uv sync
uv run python main.py
```
# 然後就沒了...
```

```markdown
# 正確做法
## Verification Commands
```bash
uv run pytest              # 必執行
uvx ty check src/          # 必執行
uvx ruff check src/ --fix  # 必執行
```
```

### ❌ 靜態不更新

CLAUDE.md 不是寫一次就放著的文件。
Boris 團隊每週更新多次。

---

## 參考來源

- [How Boris Uses Claude Code](https://howborisusesclaudecode.com/)
- [13 Expert Techniques from Claude Code Creator](https://tenten.co/learning/claude-code-13-tips-by-boris-cherny/)
- [How Boris Cherny Uses Claude Code](https://karozieminski.substack.com/p/boris-cherny-claude-code-workflow)

---

**最後更新**: 2025-02-02
