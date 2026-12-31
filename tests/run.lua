package.path="./?.lua;./?/init.lua;"..package.path
require("tests.character_test").run()
require("tests.progression_inventory_test").run()
print("All regression suites passed")
