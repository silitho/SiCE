# Folders with tests. Used by run_tests.sh, run_all_suite_tests.sh, run_longrunning_tests.sh, run_full_coverage.sh.
QUICK_DIRS="core/build core/cli core/uci core/perft core/search core/eval core/profile core/draw
    features/annotate features/bitbases features/playerstyle features/puzzles features/book/core features/book/from_pgn features/book/learning
    features/chess960 features/epd features/fingerprint features/montecarlo features/position_learning
    features/strength features/swindle features/syzygy features/xboard tools tools/fuzz tools/spsa tools/tuner"
# Depend on the speed of the computer and want it idle. core/build/full compiles SiCE several times (into build/checks).
TIMED_DIRS="core/timing performance core/build/full"
