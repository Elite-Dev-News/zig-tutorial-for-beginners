# Zig tutorial for beginners: wordcount

Companion repo for the Elite Dev News video ["Zig Tutorial for Beginners: Learn Zig 0.17 from Zero by Building a CLI"](https://youtu.be/mEMR9tB_-LQ).

`wordcount` is a tiny `wc`: it counts the lines, words and bytes in a file, and it
also tells you the most common word. It is about 130 lines of Zig in one file,
`src/main.zig`, and it uses the parts of Zig a beginner meets first:

- `pub fn main(init: std.process.Init)`: main receives an allocator, `io` and the args
- reading a file with `std.Io.Dir.cwd().readFileAlloc`
- errors as values: `try`, `catch |err|`
- optionals: `?Top` and `if (top) |t|`
- an allocator you pass in, `defer` to free, and a hash map
- printing to stdout through a buffered writer, then `flush()`
- `test` blocks, run with `zig build test`

## Video

Video: https://youtu.be/mEMR9tB_-LQ

| Chapter | Code |
|---|---|
| 0:00 What we build | `sample.txt`, the final run next to `wc` |
| 1:14 Install Zig 0.17, zig init and zig build run | `build.zig`, `build.zig.zon` |
| 3:46 Hello world in 0.17: writers, flush, const vs var | `src/main.zig` lines 77-93 (the stdout writer and `flush()`) |
| 6:17 Error handling: try, catch and optionals | `src/main.zig` lines 53-75 (`catch \|err\|`), 35-51 and 86-91 (`?Top`) |
| 8:40 Allocators and defer: find a memory leak | `src/main.zig` lines 35-51 and 74 (`defer`) |
| 10:36 Tests, Debug vs ReleaseFast, cross-compiling | `src/main.zig` lines 98-126, `zig build test`, `zig build -Dtarget=...` |

## You need

Zig **0.17.1**. Zig is not 1.0 yet and the standard library changes between
versions, so code written for 0.14, 0.15 or 0.16 often does not compile on 0.17.
Download it from https://ziglang.org/download/, unpack it, and put the folder on
your `PATH`:

```bash
zig version   # 0.17.1
```

The very first `zig build` (or `zig init`) on a new machine can be silent for close
to a minute while Zig compiles its build system once. After that it is fast.

## Build, run, test

```bash
zig build                       # builds zig-out/bin/wordcount
zig build run -- sample.txt     # build, then run it on sample.txt
zig build test --summary all    # runs the test blocks in src/main.zig
```

```
$ zig build run -- sample.txt
3 lines, 19 words, 109 bytes
most common word: no (4 times)
$ wc sample.txt
  3  19 109 sample.txt
```

Release builds and cross-compiling use the same command:

```bash
zig build -Doptimize=small                          # small, no safety checks
zig build -Dtarget=x86_64-windows -Doptimize=small  # wordcount.exe for Windows
zig build -Dtarget=aarch64-linux -Doptimize=small   # 64-bit ARM Linux
```

The modes are `debug` (the default), `safe`, `fast` and `small`. Only `debug`
and `safe` keep the checks for overflow and out-of-bounds indexes.

## How it works

- Words are split on spaces, tabs and line breaks, like `wc`. `The` and `the` are
  different words, and punctuation stays on the word (`flow.` is one word).
- A line is counted for every `\n`, like `wc`, so a last line without `\n` is not counted.
- The file is read into memory (up to 10 MiB). The words are slices of that memory,
  not copies, so the hash map stores no strings of its own.
- On a tie, the word that reached the top count first wins.

## Things that surprised us

- Forget `flush()` and the program prints nothing on stdout, with exit code 0.
- An unused local, or a `var` you never change, is a compile error, not a warning.
- In Debug builds, a leak is reported with the line that allocated, but the exit
  code is still 0. In `zig build test` a leak fails the test.
- `std.Io.File.Writer.init` (the writer used here and in the `zig init` template)
  writes at a file position. When stdout is a file that another command already
  wrote to, as in `(echo hi; wordcount sample.txt) > out.txt`, it overwrites the
  `hi`. A pipe or `>>` is fine. `.initStreaming` avoids it.

## License

MIT, see [LICENSE](LICENSE).
