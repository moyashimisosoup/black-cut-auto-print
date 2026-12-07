# APP-033｜M8 最終受入（本人管理 Windows）
2026-12-08 JST / v0.7.4-rc.2 / build 70402 / Draft PR #11

正式配信・main統合は実機検収後、別途本人承認。公開Repoには実原稿・実ログ・秘密鍵を保存しない。

## 1. 実機のポータブル評価（署名なし・自動更新OFF）
- 最新M5 CIの linux-synthetic / windows-build が成功していることを確認。Artifactは版とHEADを照合して取得し、VERIFY_PACKAGE.batで整合性を確認。ZIPのダウンロード期限にも注意。試験用管理版は配布していない。
- 旧版・トレイ常駐を終了。設定DB・出力を別媒体に退避。実験用の専用受信・加工フォルダを指定し、MF Scan Utilityの通常保存先は変更しない。
- JST表示、赤緑境界、0/1/2/3/5mmの比較、A4片面1部、紙面保護を確認。
- 印刷OFF監視から再加工を選択し、停止完了→カット量指定→印刷なし→手動で監視再開を確認。
- Canon MF244dwで手動紙確認、③許可→④監視→新規JPEGを3件連続でスキャン。各1枚、二重印刷なし。起動前の画像、停止中、再起動、オフラインを自動再送しない。
- JOB_STATUS_PRINTEDが観測できた新規JPEGのみごみ箱へ移る。不明状態では元JPEGが保持されることを確認。プリンターがPRINTEDを通知しない場合は原稿保持を正常な安全動作と判定。

## 2. 署名付きステージング管理版
Windowsの隔離VMまたは別ユーザープロファイルで、実運用データと分ける。同じAppId・AppMutex・インストール先・レジストリを利用するため試験と本番を同じユーザーで混在させない。
- PR #11 の最新HEADを確認して取得。Python 3.13 x64 と Inno Setup 6、requirements-m5-windows.txt、PyInstaller 6系を準備。
- PowerShellで `./packaging/prepare_winsparkle.ps1 -Destination $newDirectoryOutsideRepo`。公式ZIPの固定SHA256確認後に展開される。公式アーカイブの x64/Release/WinSparkle.dll、bin/winsparkle-tool.exe、COPYING、COPYING.expat を使う。
- Repo外・本人管理の試験鍵を公式 `winsparkle-tool.exe generate-key --file <new-key-file>` で生成。既存鍵に上書きしない。ログ/チャットには秘密鍵を出さない。出力の Public key の値のみ使用。
- Aは現版 v0.7.4-rc.2 / 70402。Bは隔離されたローカルの同一ソース作業コピーで版を 0.7.4-rc.3 / 70403 へ変更し、比較のため別のディレクトリへ保存。これらの版は正式版に転用しない。ステージングHTTPS feedは本人管理の信頼できる証明書を使用。証明書検証の無効化は禁止。
- 各作業コピーで `./packaging/build_managed.ps1 -PublicKey $testPublicKey -WinSparkleDll $dll -DllSha256 $dllHash -WinSparkleLicense $copying -Iscc $iscc -StagingFeedUrl $testFeedUrl`。出力は dist/managed-staging。DLL、COPYINGとCOPYING.expatを同梱。
- Bの作業コピーで `python packaging/prepare_appcast.py --installer $setupB --tool $tool --private-key $testKey --public-key $testPublicKey --previous-build 70402 --output $newAppcastXml`。公式署名・再検証後のみ生成される。試験専用コピーのXML enclosure URLを本人管理HTTPS上のBのURLに変更（署名・長さは不変）。
- A初回インストール、設定保存、自動更新ONを明示同意、終了、B配信、A再起動→Bへの更新→B起動、設定・DB保持、印刷OFFを確認。自動更新OFFなら通常確認の動作を確認。
- 署名欠落・改ざん・別鍵・旧版・オフライン・キャンセル・失敗時の保全。過去の正規署名済みインストーラーに高い偽appcast版を付けても、インストーラーの埋込buildが低ければ拒否されることを確認。
- HKCU Software/APP-033/BlackCutPrint の HighestManagedBuild は意図的にアンインストール後も保持。低い版を再導入する復旧は本人が明示判断した場合のみ。原則は設定/DBのバックアップを保持して同版以上の検証済みインストーラーを再導入。水準を下げる操作を自動化しない。

## 3. 本番導入の判定
両方合格後に正式鍵を本人管理の保管先で別途生成し、公開鍵だけをビルドに渡す。試験鍵やステージングfeedを本番に流用しない。正式版番号・buildは全既配布版より高くする。インストーラーを署名し、公開資産のSHA照合後にfeedを更新する。WinSparkle EdDSAとAuthenticode署名は別。Windowsの警告を恒常無効にしない。
- 結果記録は PASS / FAIL / NOT RUN と版・HEAD・CI・実機検収日時・観測事実のみ。鍵、実原稿・実パス・個人情報は記録禁止。
- 正式公開とmain統合はこの判定後に本人の承認を別途取得。
