package.path="./?.lua;./?/init.lua;"..package.path
require("tests.character_test").run()
require("tests.progression_inventory_test").run()
require("tests.inventory_transaction_test").run()
require("tests.expedition_test").run()
require("tests.dungeon_view_test").run()
require("tests.company_recovery_test").run()
require("tests.save_test").run()
print("All regression suites passed")
