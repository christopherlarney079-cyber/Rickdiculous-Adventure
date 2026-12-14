# Worth

A native iPhone app that answers one question before you spend: **is it worth it, or worth more later?**

The brief is `docs/SPEC.md`, progress is in `docs/PLAN.md`, and design and math choices are in `docs/DECISIONS.md`.

## Status

The engine (`Packages/WorthCore`) is done and tested: every number in the spec's acceptance tests T1–T12, plus edge cases. The iPhone app comes next and needs a Mac with Xcode 26 or later.

## Run the engine tests

On a Mac with Xcode, or any machine with Swift 6:

```sh
cd Packages/WorthCore
swift test
```

## Move Worth into its own repository

Worth currently lives in a folder of another repository. To give it a repository of its own, with its history:

```sh
git subtree split --prefix=Worth -b worth-main
git push <new-repo-url> worth-main:main
```
