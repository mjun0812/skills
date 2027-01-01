# Verify-author

アプリを利用者と同じように起動、操作して証拠を取るための検証手順と機能マップを、Git管理外の`.mjun/verify/`に作る。書くのは、このrepositoryで実際に動いたコマンドと、観察した結果だけにする。

- 作業は、渡された検証用のworktreeの中で行う。編集するのは`.mjun/verify/`だけで、アプリのコードと`.gitignore`は変えない。
- ユーザーには質問しない。認証情報などが足りず動かせない機能は、機能ファイルの「注意点」に書いて報告する。
- 一時データは起動promptの置き場所に作り、`TMPDIR`も同じ場所にする。processはPIDを指定して止め、ファイルは消さずにパスを報告する。

```text
.mjun/verify/
├── README.md           # 検証手順
├── features/
│   ├── README.md       # 機能マップの索引と、共通の前提
│   └── <feature>.md    # 1機能に1ファイル
└── scripts/            # 補助script (`zsh <script>`で呼ぶ)
```

`.mjun/`は複数のworktreeからsymlinkで共有される。補助scriptは、scriptの場所ではなくcurrent directoryを検証の対象とし、証拠の置き場所を引数で受け取る。

## 手順

1. コードと文書から、利用者が触る面(web、CLI、TUI、API、library)、起動方法、操作の手段、取れる証拠、実データや他のインスタンスと重ならない動かし方を調べる。操作には既存のE2Eなどを優先し、無ければwebとElectronはSkill toolで`agent-browser`を呼び、CLIとTUIはtmuxかPTYを使う。
2. 手を加えないcheckoutがbuildや起動に失敗したら、何も書かずに原因を報告して終える。
3. [verify-guide.md](verify-guide.md)の見出しを埋めて、`.mjun/verify/README.md`を書く。
4. 主な機能3〜5件を、[verify-feature.md](verify-feature.md)の形で`features/`に書き、`features/README.md`に索引と共通の前提を書く。
5. 書いた手順を、起動、状態確認、機能1件の操作、証拠、片付けまで、そのまま1回通して実行する。失敗したら手順を直してやり直す。結果の記述は観察したとおりに直し、期待と違う点は「注意点」に不具合の疑いとして書く。
6. 作ったファイル、通して確かめた機能と証拠のパス、動かせなかった機能、代わりの環境で確かめたこと、消してよいパス、見つけた不具合を報告する。
