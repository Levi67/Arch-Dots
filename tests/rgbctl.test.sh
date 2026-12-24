# rgbctl (Python): pure helpers, via tests/rgbctl_test.py.

test_rgbctl_unit() {
    XDG_CONFIG_HOME="$T/cfg" XDG_RUNTIME_DIR="$T/run" python3 -I -B "$TESTS_DIR/rgbctl_test.py"
}
