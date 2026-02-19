# CowVision2 - Vision Pro 牛管理システム 仕様書

## プロジェクト概要

Vision Proを使用した牛の個体識別・情報管理システム。スクリーンショットを利用した画像認識により、Enterprise版のメインカメラアクセス制限を回避しながら、牛の顔認識と耳標番号のOCRを実現する。

## システム要件

### ハードウェア
- Apple Vision Pro（個人アカウント版）
- Mac（Xcode開発環境）
- 同一LAN内のローカルサーバ

### ソフトウェア
- visionOS 1.0以降
- Xcode（最新版）
- ローカルサーバ（FastAPI/Flask想定）

## システムアーキテクチャ

```
┌─────────────────────────────────────────────────────┐
│              Vision Pro Application                 │
│                                                     │
│  ┌─────────────┐  ┌──────────────┐  ┌───────────┐ │
│  │   Window    │  │  Immersive   │  │  Photos   │ │
│  │     UI      │  │    Space     │  │ Framework │ │
│  │  (SwiftUI)  │  │ (RealityKit) │  │  (監視)   │ │
│  └─────────────┘  └──────────────┘  └───────────┘ │
│                                                     │
│  ┌─────────────┐  ┌──────────────┐  ┌───────────┐ │
│  │  Core ML    │  │   Vision     │  │ URLSession│ │
│  │   (YOLO)    │  │  Framework   │  │   (API)   │ │
│  │   推論       │  │    (OCR)     │  │           │ │
│  └─────────────┘  └──────────────┘  └───────────┘ │
└─────────────────────────────────────────────────────┘
                         │
                         │ WiFi (同一LAN)
                         │ REST API
                         ↓
┌─────────────────────────────────────────────────────┐
│              Local Server (Farm)                    │
│                                                     │
│  ┌─────────────┐  ┌──────────────┐                │
│  │  REST API   │  │   Database   │                │
│  │ (FastAPI)   │  │  (個体情報)   │                │
│  └─────────────┘  └──────────────┘                │
└─────────────────────────────────────────────────────┘
```

## 処理フロー

### 1. スクリーンショット撮影
- ユーザーがVision Proの物理ボタンでスクリーンショット撮影
- 写真ライブラリに自動保存

### 2. 自動検出・処理
```
スクリーンショット検出
    ↓
YOLO推論（牛の顔検出）
    ↓
耳標領域抽出
    ↓
OCR処理（Vision Framework）
    ↓
API呼び出し（個体番号で検索）
    ↓
個体情報取得
    ↓
3D空間にオーバーレイ表示
```

### 3. 情報表示
- Mixed Realityで牛の近くに個体情報を表示
- カメラID、位置情報、その他メタデータの可視化

## 技術スタック

### Vision Pro側

| コンポーネント | 技術 | 用途 |
|--------------|------|------|
| UI Framework | SwiftUI | メインUI、設定画面 |
| 3D Rendering | RealityKit | 情報オーバーレイ表示 |
| 空間認識 | ARKit | 位置トラッキング |
| 画像検出 | Photos Framework | スクリーンショット監視 |
| 物体検出 | Core ML (YOLO) | 牛の顔検出 |
| 文字認識 | Vision Framework | 耳標番号OCR |
| API通信 | URLSession | サーバとの通信 |

### サーバ側（想定）

| コンポーネント | 技術候補 | 用途 |
|--------------|---------|------|
| API | FastAPI / Flask | REST API提供 |
| Database | SQLite / PostgreSQL | 個体情報管理 |
| Form Data | 2D形式（詳細未定） | データ構造 |

## 制約・工夫

### Enterprise版制約の回避
- **問題**: メインカメラAPIはEnterprise版のみ利用可能
- **解決策**: スクリーンショット機能を活用
  - ユーザーが手動で撮影
  - Photos Frameworkで自動検出
  - バックグラウンドで処理実行

### メリット
- ✅ 個人アカウントで開発可能
- ✅ App Store配布可能
- ✅ ユーザーの意図的な操作（プライバシー配慮）

### デメリット
- ❌ リアルタイム性が低い
- ❌ ユーザーの操作が必要
- ❌ 撮影タイミングの最適化が困難

## Xcodeプロジェクト設定

```
Product Name: CowVision
Team: Remon Nakashima
Organization Identifier: com.siders
Bundle Identifier: com.siders.CowVision

Initial Scene: Window
Immersive Space Renderer: RealityKit
Immersive Space: Mixed
Testing System: Swift Testing
```

### 設定理由

**Initial Scene: Window**
- 最初は通常のUIで起動
- 設定画面、履歴表示など

**Immersive Space: Mixed**
- 現実空間（牛舎）に仮想情報をオーバーレイ
- パススルー映像と3D CGの合成

**Renderer: RealityKit**
- Appleの推奨3Dフレームワーク
- SwiftUIとの統合が容易

## 実装フェーズ

### Phase 1: UI/UXプロトタイプ（優先）
- [x] プロジェクト作成
- [ ] メイン画面レイアウト
  - スクリーンショット待機UI
  - ステータス表示
- [ ] 検出中アニメーション
- [ ] 結果表示UI（モックデータ）
- [ ] エラーハンドリング画面

### Phase 2: コア機能実装
- [ ] スクリーンショット自動検出
  - Photos Framework統合
  - バックグラウンド処理
- [ ] YOLO CoreML統合
  - .pt → .mlmodel 変換
  - 推論パイプライン
- [ ] OCR実装
  - Vision Framework統合
  - 耳標番号抽出
- [ ] API通信
  - URLSession実装
  - エラーハンドリング

### Phase 3: 3D表示・最適化
- [ ] RealityKit統合
  - 3D空間への情報配置
  - 位置トラッキング
- [ ] パフォーマンス最適化
  - 推論速度改善
  - メモリ管理
- [ ] UX改善
  - フィードバック最適化
  - エラー処理強化

## データフロー

### API仕様（想定）

**リクエスト**
```
GET /api/cow/{ear_tag_number}
Host: 192.168.x.x:8000
```

**レスポンス**
```json
{
  "ear_tag": "12345",
  "name": "さくら",
  "birth_date": "2023-04-15",
  "breed": "ホルスタイン",
  "camera_id": "CAM-003",
  "location": {
    "barn": "第2牛舎",
    "section": "B-12"
  },
  "health_status": "良好",
  "last_checkup": "2026-02-10"
}
```

## YOLOモデル

### モデルファイル
- **ファイル名**: `Cow face.pt`
- **フォーマット**: PyTorch (.pt)
- **用途**: 牛の顔検出
- **変換**: .pt → CoreML (.mlmodel)

### 変換手順（Phase 2で実装）
```bash
# Python環境で実行
pip install coremltools
pip install ultralytics

# 変換スクリプト
python convert_yolo_to_coreml.py
```

## 開発環境

### 必要なもの
- [x] Mac（Apple Silicon推奨）
- [x] Xcode 15以降
- [x] Vision Pro実機
- [ ] YOLO モデル (.pt ファイル)
- [ ] ローカルサーバ環境

### オプション
- [ ] TestFlight配布（テスト用）
- [ ] 牛舎での実地テスト環境

## 次のステップ

1. **Xcodeプロジェクト作成**
   - 上記設定でプロジェクト新規作成
   - 初期ファイル構造確認

2. **YOLOモデル確認**
   - Cow face.pt の入手/作成状況確認
   - CoreML変換の準備

3. **UI/UXプロトタイプ開発**
   - モックデータで画面フロー作成
   - ユーザー体験の検証

## 備考

- 開発経験: vibecoding での visionOS 開発経験あり
- 関連技術: Android/Kotlin, YOLO11（人検出経験）, Flutter
- 研究分野: 画像認識、コンピュータビジョン

---

**作成日**: 2026-02-13  
**バージョン**: 1.0  
**作成者**: Remon Nakashima