# CLAUDE.md 通用模板 v2.0

基於 Boris Cherny（Claude Code 核心開發者）13 條開發心法設計

**設計原則**:
- 🎯 **驗證優先**: 給 Claude 驗證工作成果的方式（提升品質 2-3 倍）
- 📝 **活文件**: 持續更新，記錄 Claude 的錯誤行為
- ✂️ **保持精簡**: 建議 ≤ 3,000 tokens

---

# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**專案名稱**: [名稱]
**用途**: [一句話描述]
**技術棧**: [主要技術]

---

## Development Commands

### 環境設定
```bash
# 安裝依賴
[安裝指令]

# 啟動開發伺服器
[執行指令]
```

### Git 工作流
```bash
# 建立功能分支
git checkout -b feature/[name]

# 提交格式
git commit -m "type(scope): description"
```

---

## Verification Commands

**🎯 核心原則**: 每次修改後，Claude 必須執行驗證

### 必執行驗證
```bash
# 1. 測試
[測試指令]

# 2. 型別檢查
[型別檢查指令]

# 3. Lint
[lint 指令]

# 4. 建置
[建置指令]
```

### 驗證清單
修改程式碼後，依序執行：
- [ ] 測試通過
- [ ] 無型別錯誤
- [ ] Lint 無警告
- [ ] 建置成功

### 驗證失敗處理
```
驗證失敗 → 檢查錯誤訊息 → 修復問題 → 重新驗證 → 全部通過 ✅
```

---

## Anti-Patterns & Learnings

**📝 活文件規則**: Claude 犯錯時立即新增記錄

### 錯誤行為紀錄（持續更新）

| 日期 | ❌ 錯誤行為 | ✅ 正確做法 |
|------|------------|------------|
| [日期] | [錯誤描述] | [正確做法] |

### 禁止事項

- ❌ [禁止事項 1]
- ❌ [禁止事項 2]
- ❌ [禁止事項 3]

### 更新時機

- Claude 產生錯誤輸出時 → 立即新增記錄
- PR 審查發現問題時 → 使用 @.claude 標籤更新
- 每週審視 → 精簡過時記錄

---

## Architecture

> 選填章節：僅中大型專案需要

### 架構概覽
```
[ASCII 架構圖]
┌─────────────────┐
│   [層級 1]       │
├─────────────────┤
│   [層級 2]       │
├─────────────────┤
│   [層級 3]       │
└─────────────────┘
```

### 核心模組

| 目錄 | 用途 |
|------|------|
| `src/[模組]/` | [描述] |

---

## Claude Code Integration

> 選填章節：使用進階 Claude Code 功能時填寫

### 斜線命令 (.claude/commands/)

| 命令 | 用途 |
|------|------|
| `/[command]` | [說明] |

### Hooks 設定

```yaml
# .claude/settings.json - PostToolUse hook
{
  "hooks": {
    "PostToolUse": ["[格式化指令]"]
  }
}
```

### 權限白名單

```bash
# 預授權的安全指令（via /permissions）
[安全指令 1]
[安全指令 2]
```

---

## Error Handling

> 選填章節：有複雜錯誤處理需求時填寫

### 例外類別
```
[BaseError]
├── [Error1]  → [說明]
└── [Error2]  → [說明]
```

### 常見錯誤

| 錯誤 | 原因 | 解決 |
|------|------|------|
| `[Error]` | [原因] | [解決] |

### 除錯指令
```bash
# 查看 Log
[log 指令]

# 檢查狀態
[狀態指令]
```

---

## References

| 文件 | 說明 |
|------|------|
| `README.md` | 專案總覽 |
| `docs/` | 詳細文件 |

---

**最後更新**: [日期]

---

# 模板使用說明

## 必填章節（4 個）
1. **Project Overview** - 專案基本資訊
2. **Development Commands** - 開發指令
3. **Verification Commands** - 驗證指令（最重要！）
4. **Anti-Patterns & Learnings** - 錯誤紀錄

## 選填章節（4 個）
5. **Architecture** - 架構說明
6. **Claude Code Integration** - 進階整合
7. **Error Handling** - 錯誤處理
8. **References** - 參考文件

## Token 建議
- 最小版: ≤ 1,500 tokens（僅必填章節）
- 完整版: ≤ 3,000 tokens
- Boris 團隊: 2,500 tokens

## 活文件維護
- **更新頻率**: 每週多次（Claude 犯錯時立即更新）
- **版本控制**: 納入 git 追蹤
- **團隊協作**: 所有人都可更新
