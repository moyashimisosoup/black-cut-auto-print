# AGENTS.md｜黒部分カット自動印刷機

## 正本と優先順位
1. [詳細仕様書 v0.3](docs/spec/BLACK_CUT_AUTO_PRINT_SPEC_v0.3_20261121.md)の機能要件FR・画像処理IP・検証IMG/OPS・設計決定ADRを確認する。
2. [ロードマップ](docs/ROADMAP.md)のマイルストーンと未完了事項に従う。
3. 本文と仕様書に矛盾があれば勝手に仕様を上書きせず、差分と根拠を整理して小さく訂正する。

## 絶対に守る動作
- MF244dw本体側の既存「スキャン→PC保存」を壊さない。独自のスキャナー制御を追加しない。
- **上下左右・四辺すべての黒背景**を初期要件とする。黒画素の一律白化は禁止。
- 紙面内の黒文字・図版・中央綴じ目を保全し、切り抜きが不確実なら印刷せずHOLDする。
- 原稿の向きをOCRなしで断定しない。原寸はDPI/較正がない限り保証しない。
- 通常のスキャン保存先と自動印刷用の専用受信フォルダを分離する。
- 監視OFF・起動前ファイル・再起動後の中断ジョブを勝手に自動印刷しない。
- 1スキャンにつき印刷ジョブ送信は最大1回。スプーラー送信成功と印刷完了は区別する。
- 元原稿を上書きせず、結果・原因・処理状態を再確認できるようにする。

## 現段階（v0.7.4-rc.2 / build 70402 / M8 実機検収待ち）

- 最新の開発正本は [Draft PR #11](https://github.com/moyashimisosoup/black-cut-auto-print/pull/11) / feature/app033-m8-winsparkle-20261127（base #10）。最終受入は [M8_OWNER_ACCEPTANCE](docs/M8_OWNER_ACCEPTANCE.md)。正式配信・main統合は実機合格と別途承認までHOLD。
- 旧版への巻き戻しを管理版インストーラーの埋込build番号とHKCUのHighestManagedBuildで拒否。実機・本人管理署名鍵・稼働中feedはCIと別に確認。
- 公式ZIPのハッシュ照合、管理版生成、公式EdDSA署名、改ざん・旧版拒否をWindows CIで実地試験。試験鍵と試験用管理版は公開しない。

- M1はmain、M2〜M6はDraft PR #1〜#7。統合候補は[Draft PR #8](https://github.com/moyashimisosoup/black-cut-auto-print/pull/8)（base：main）、許可ボタンの操作順改善は[Draft PR #9](https://github.com/moyashimisosoup/black-cut-auto-print/pull/9)（base：#8のブランチ）。**mainへのマージはまだ行わない**。
- [M7実機検収手順](docs/M7_AUTO_PRINT_ACCEPTANCE.md)と[ROADMAP](docs/ROADMAP.md)の最新状態を最初に確認する。
- 画像の回転/DPI/nominal-fit/内側カット量を変えると自動印刷許可が解除される。試し刷りに使う画像はレポートから現設定と一致を確認する。
- プリンター候補の表示や前回の選択を復元するだけでは無人印刷をONにできない。再起動時には監視・印刷の許可をOFFにする。
- ユーザーが明示的に③から試し刷りを省略する場合は確認ダイアログを要する。検証済みと取り違えない。[決定ADR-010/011](docs/M7_QUICK_ARM_AND_CLEANUP.md)。
- 「元JPEGをごみ箱へ」既定ONは新規印刷対象のみ。WindowsスプーラーのPRINTED通知がない限り消さず、パス・元画像指紋を確認。元画像の無条件削除や完全削除はしない。
- Windowsでの合成試験とEXE生成を本番合格と混同しない。**Canon MF244dw実紙A4片面1部→連続3回→停止・オフライン**を実機で検収するまではRC扱い。
- 元の書籍の画像・ログ・Windowsの実パスはPublic Repoへ格納しない。実機試験から得られた問題と診断値のみ、安全な範囲で記録する。

## 実装上の境界
- Python・OpenCV・Pillow・watchdog・pywin32等を候補とするが、依存は最小限にして実測で選ぶ。
- Windows印刷ドライバー経由で印刷する。生のUSBコマンド・独自RAWプリンタデータを使用しない。
- 実装、GitHub保存、CI成功、Windows実機印刷、紙の排出確認を別の達成項目にする。
- 可能なら小さなPRとテストで変更し、作業終了時にはコミットと再開手順を残す。
- UIの過剰実装・テスト目的のテスト・マルチプラットフォーム化を初期段階では避ける。

## 公開リポジトリの安全
- このRepoはPublic。書籍・教材の現物スキャン、個人情報、認証情報、実PCのパス、スキャンログはアップロードしない。
- テスト画像は自作の合成画像だけコミットする。
- スキャン原稿の外部送信・クラウド自動アップロードを実装しない。
- Web公開・EXE配布は今回の設計保存とは別の明示判断を必要とする。

## 参考
- [App Factory申請 Issue #22](https://github.com/moyashimisosoup/app-factory/issues/22)
- [Session Deck全体台帳](https://github.com/moyashimisosoup/session-deck/blob/main/docs/APP_PORTFOLIO.md)
- 作業範囲：APP-033 / 統合版候補 M7・実機受入
