# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**專案名稱**: Mini-PACS DICOM Batch Downloader
**用途**: Rust CLI 工具，從 Orthanc PACS 批次下載 DICOM 檔案（支援 C-MOVE 與直接下載）
**技術棧**: Rust, Tokio, Reqwest, Clap, DICOM-object

---

## Development Commands

### 建置與執行
```bash
cd dicom_download_cli

# 建置
cargo build
cargo build --release

# C-MOVE 工作流（推送到目標 AET）
cargo run -- remote -i input.csv --url <orthanc> --modality <AET> --target <AET>

# 直接下載工作流（存到本地）
cargo run -- download -i input.csv --output <dir> --url <orthanc>
```

---

## Verification Commands

**🎯 核心原則**: 每次修改後，Claude 必須執行驗證

### 必執行驗證
```bash
# 1. 編譯檢查
cargo check

# 2. Lint
cargo clippy

# 3. 格式化
cargo fmt
```

### 驗證清單
- [ ] `cargo check` 0 錯誤
- [ ] `cargo clippy` 0 警告
- [ ] `cargo fmt` 無變更

---

## Anti-Patterns & Learnings

**📝 活文件規則**: Claude 犯錯時立即新增記錄

### 錯誤行為紀錄

| 日期 | ❌ 錯誤行為 | ✅ 正確做法 |
|------|------------|------------|
| - | 在 core 函數中做 IO | Functional Core / Imperative Shell 模式 |
| - | 硬編碼 concurrency | 用 `buffer_unordered(concurrency)` 可設定 |
| - | 忽略 CSV column 名稱變體 | 支援 `AccessionNumber`/`accession`/`acc` |
| - | 未註冊雙向 AET | C-MOVE 前確認雙方 PACS 都有註冊對方 |

### 禁止事項

- ❌ 在 pure function 中做 HTTP/File IO（破壞 Functional Core）
- ❌ 忽略 config 優先順序（CLI > TOML > defaults）
- ❌ C-MOVE 前不檢查 AET 註冊狀態

---

## Architecture

### Functional Core / Imperative Shell
```
Pure Functions (Core Logic)
     ↑
     │ 無 IO
     ↓
Imperative Shell (HTTP, File IO)
```

### 模組結構
| 模組 | 用途 |
|------|------|
| `main.rs` | CLI 進入點（clap），async 協調 |
| `client.rs` | `OrthancClient` HTTP 客戶端 |
| `config.rs` | 設定載入、合併、篩選邏輯 |
| `processor.rs` | C-MOVE 工作流實作 |

### Config 優先順序
```
CLI flags → config/dicom_download_cli.toml → Code defaults
```

### 資料流
```
CSV/JSON → Parse Accessions → Query Orthanc → Filter Series → Download/C-MOVE → Report
```

---

## Error Handling

### 常見錯誤

| 錯誤 | 原因 | 解決 |
|------|------|------|
| C-MOVE 失敗 | AET 未雙向註冊 | 檢查 `--modality` 和 `--target` 設定 |
| 找不到 Accession | CSV column 名稱不符 | 確保有 `AccessionNumber`/`accession`/`acc` |
| 連線逾時 | Orthanc 無回應 | 檢查 `--url` 和網路連線 |

### AET 設定檢查
- `--modality`: 你的 Orthanc 中註冊的遠端 AET 名稱
- `--target`: 遠端 Orthanc 如何識別你的本地 Orthanc
- 雙方 PACS 必須互相註冊才能 C-MOVE

---

## References

| 文件 | 說明 |
|------|------|
| `config/dicom_download_cli.toml` | 執行時設定檔 |
| `Cargo.toml` | 依賴定義 |

---

**最後更新**: 2025-02-02
