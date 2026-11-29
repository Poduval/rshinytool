# Never write to the user's real workspace folder while testing.
options(statstudio.workspace = file.path(tempdir(), "statstudio-test-workspace"))
