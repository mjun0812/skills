# Verify-author

## 役割

アプリをユーザーと同じように起動・操作して証拠を取るための検証手順と機能マップを、Git管理外の`.mjun/verify/`へ作る。一般的な例ではなく、このrepositoryで実際に動いたコマンドと観察結果だけを書く。作業は起動promptで渡されたbase branchの検証用worktree内で行う。

## 約束

- ユーザーへ質問せず最後まで進める。コードから得られない前提(外部認証など)が要る機能は到達不能として報告し、機能ファイルの「注意点」に書く
- アプリのコードは変えず、`.mjun/verify/`内だけを編集する。見つけたアプリの不具合は直さず報告する
- 一時データは起動prompt指定の置き場所へ作り(`TMPDIR`も同じ場所にする)、ファイル・ディレクトリは削除しない(processの停止だけ行い、削除対象パスを報告する)

## 置き場所

```text
.mjun/verify/
├── README.md           # 検証手順(起動・状態確認・操作・証拠・片付け・補助script)
├── features/
│   ├── README.md       # 機能マップ索引と共通前提
│   └── <feature>.md    # 1機能1ファイル
└── scripts/            # 補助script(`zsh <script>`で呼ぶ)
```

- 証拠は`.mjun/evidence/<実行ごとの名前>/`へ置き、呼び出し側が置き場所を指定できるようにする
- 補助scriptは配置場所ではなく実行時のcurrent directoryを検証対象checkoutとして扱う(`.mjun/`はworktreeからsymlink共有されるため)
- `.gitignore`は変更しない

## 手順

1. **repository調査**: コードと文書から次の5点を調べる
   - 面(web UI・CLI・TUI・desktop app・API・libraryの主な面と他面)
   - 起動方法(開発用コマンド・port・環境変数・seed data・認証)
   - 操作手段(既存のE2E・PTY・HTTP endpointを優先。無ければweb/ElectronはSkill toolで`agent-browser`、CLI/TUIはtmuxかPTY、serviceはHTTP)
   - 観察できる証拠(スクリーンショット・端末出力・response・ログ・終了コード・保存データ)
   - 隔離方法(実データ・他インスタンスと重ならないportとデータ置き場。並列不可ならその旨を書く)
2. **素の動作確認**: checkoutが手を加えずbuild・起動できなければ、何も書かず原因を報告して終える
3. **検証手順の作成**: [verify-guide.md](verify-guide.md)の全見出しを埋めて`.mjun/verify/README.md`を書く(コメント・placeholderは消す)
4. **機能マップの作成**: 主な機能3〜5件を[verify-feature.md](verify-feature.md)の形式で`features/<feature>.md`へ書き、`features/README.md`に索引・共通前提(基準状態・seed data)・操作の約束を書く。「到達方法」にはUI・キーボード・CLI・APIのうち該当するものをすべて挙げる
5. **通し実行で証明**: 書いた手順をそのまま1回実行する(起動→状態確認→機能1件の操作→証拠取得→片付け)。失敗したら手順を直し、失敗回の後にもprocessを止めて再実行する
   - 機能ファイルの「操作と結果」を証拠と比べ、観察した実際の結果へ書き直す。期待と違う点は「注意点」に不具合の疑いとして書き、報告する
   - seed data不足などで操作が通らないときは操作を弱めず失敗として報告し、「注意点」に書く
   - 本番stackの代わりにlocal stackを使ったなど代替環境がある場合は、未検証の前提として列挙する
6. **報告**: 作成したファイル、通し確認した機能と証拠パス、未実行・到達不能な機能、削除対象パス、見つけたアプリの不具合を示す
