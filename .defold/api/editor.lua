---@meta

---Editor scripting documentation
---@class editor
editor = {}

---Docs: https://defold.com/ref/stable/editor/?q=editor.get#editor.get
---
---Get a value of a node property inside the editor.
---Some properties might be read-only, and some might be unavailable in different contexts, so you should use <code>editor.can_get()</code> before reading them and <code>editor.can_set()</code> before making the editor set them.
---@param node string|userdata Either resource path (e.g. <code>"/main/game.script"</code>), or internal node id passed to the script by the editor
---@param property string Either <code>"path"</code>, <code>"text"</code>, or a property from the Outline view (hover the label to see its editor script name)
---@return any value property value
function editor.get(node, property) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.can_get#editor.can_get
---
---Check if you can get this property so <code>editor.get()</code> won't throw an error
---@param node string|userdata Either resource path (e.g. <code>"/main/game.script"</code>), or internal node id passed to the script by the editor
---@param property string Either <code>"path"</code>, <code>"text"</code>, or a property from the Outline view (hover the label to see its editor script name)
---@return boolean value 
function editor.can_get(node, property) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.can_set#editor.can_set
---
---Check if <code>"set"</code> action with this property won't throw an error
---@param node string|userdata Either resource path (e.g. <code>"/main/game.script"</code>), or internal node id passed to the script by the editor
---@param property string Either <code>"path"</code>, <code>"text"</code>, or a property from the Outline view (hover the label to see its editor script name)
---@return boolean value 
function editor.can_set(node, property) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.resource_attributes#editor.resource_attributes
---
---Query information about a project resource
---@param resource_path string Resource path (starting with <code>/</code>) of a resource to look up
---@return table value A table with the following keys:<code>exists boolean</code>whether a resource identified by the path exists in the project<code>is_file boolean</code>whether the resource represents a file with some content<code>is_directory boolean</code>whether the resource represents a directory
function editor.resource_attributes(resource_path) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.create_directory#editor.create_directory
---
---Create a directory if it does not exist, and all non-existent parent directories.
---Throws an error if the directory can't be created.
---@param resource_path string Resource path (starting with <code>/</code>) of a directory to create
function editor.create_directory(resource_path) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.delete_directory#editor.delete_directory
---
---Delete a directory if it exists, and all existent child directories and files.
---Throws an error if the directory can't be deleted.
---@param resource_path string Resource path (starting with <code>/</code>) of a directory to delete
function editor.delete_directory(resource_path) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.external_file_attributes#editor.external_file_attributes
---
---Query information about file system path
---@param path string External file path, resolved against project root if relative
---@return table attributes A table with the following keys:                                                  <code>path string</code>                                                  resolved file path                                                  <code>exists boolean</code>                                                  whether there is a file system entry at the path                                                  <code>is_file boolean</code>                                                  whether the path corresponds to a file                                                  <code>is_directory boolean</code>                                                  whether the path corresponds to a directory                                                
function editor.external_file_attributes(path) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.execute#editor.execute
---
---Execute a shell command.
---Any shell command arguments should be provided as separate argument strings to this function. If the exit code of the process is not zero, this function throws error. By default, the function returns <code>nil</code>, but it can be configured to capture the output of the shell command as string and return it — set <code>out</code> option to <code>"capture"</code> to do it.By default, after this shell command is executed, the editor will reload resources from disk.
---@param command string Shell command name to execute
---@param ... string|nil Optional shell command arguments
---@param options table|nil Optional options table. Supported entries:                                                                                                                                          boolean <code>reload_resources</code>: make the editor reload the resources from disk after the command is executed, default <code>true</code>                                                                                                                                            string <code>out</code>: standard output mode, either:                                                                                                                                                      <code>"pipe"</code>: the output is piped to the editor console (this is the default behavior).                                                                                                                                                        <code>"capture"</code>: capture and return the output to the editor script with trailing newlines trimmed.                                                                                                                                                        <code>"discard"</code>: the output is discarded completely.                                                                                                                                                                                                                                              string <code>err</code>: standard error output mode, either:                                                                                                                                                      <code>"pipe"</code>: the error output is piped to the editor console (this is the default behavior).                                                                                                                                                        <code>"stdout"</code>: the error output is redirected to the standard output of the process.                                                                                                                                                        <code>"discard"</code>: the error output is discarded completely.                                                                                                                                                                                            
---@overload fun(command: string): nil|string
---@overload fun(command: string, ...: string|nil): nil|string
---@return nil|string result If <code>out</code> option is set to <code>"capture"</code>, returns the output as string with trimmed trailing newlines. Otherwise, returns <code>nil</code>.
function editor.execute(command, ..., options) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bob#editor.bob
---
---Run bob the builder program
---For the full documentation of the available commands and options, see the bob manual.
---@param options table|nil table of command line options for bob, without the leading dashes (<code>--</code>). You can use snake_case instead of kebab-case for option keys. Only long option names are supported (i.e. <code>output</code>, not <code>o</code>). Supported value types are strings, integers and booleans. If an option takes no arguments, use a boolean (i.e. <code>true</code>). If an option may be repeated, you can use an array of values.
---@param ...commands string|nil bob commands, e.g. <code>"resolve"</code> or <code>"build"</code>
---@overload fun()
---@overload fun(options: table|nil)
function editor.bob(options, ...commands) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.browse#editor.browse
---
---Open a URL in the default browser or a registered application
---@param url string http(s) or file URL
function editor.browse(url) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.open_external_file#editor.open_external_file
---
---Open a file in a registered application
---@param path string file path
function editor.open_external_file(path) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.save#editor.save
---
---Persist any unsaved changes to disk
function editor.save() end

---Docs: https://defold.com/ref/stable/editor/?q=editor.transact#editor.transact
---
---Change the editor state in a single, undoable transaction
---@param txs transaction_step[ ] An array of transaction steps created using <code>editor.tx.*</code> functions
function editor.transact(txs) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.tx.set#editor.tx.set
---
---Create a set transaction step.
---When the step is transacted using <code>editor.transact()</code>, it will set the node's property to a supplied value
---@param node string|userdata Either resource path (e.g. <code>"/main/game.script"</code>), or internal node id passed to the script by the editor
---@param property string Either <code>"path"</code>, <code>"text"</code>, or a property from the Outline view (hover the label to see its editor script name)
---@param value any A new value for the property
---@return transaction_step result A transaction step
function editor.tx.set(node, property, value) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.open_resource#editor.ui.open_resource
---
---Open a resource, either in the editor or in a third-party app
---@param resource_path string Resource path (starting with <code>/</code>) of a resource to open
function editor.ui.open_resource(resource_path) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.horizontal#editor.ui.horizontal
---
---Layout container that places its children in a horizontal row one after another
---@param props table Optional props: <code>children component[]</code>array of child components<code>padding string, number</code>empty space from the edges of the container to its children; either: <code>editor.ui.PADDING.NONE</code><code>editor.ui.PADDING.SMALL</code><code>editor.ui.PADDING.MEDIUM</code><code>editor.ui.PADDING.LARGE</code>non-negative number, pixels<code>spacing string, number</code>empty space between child components, defaults to <code>editor.ui.SPACING.MEDIUM</code>; either: <code>editor.ui.SPACING.NONE</code><code>editor.ui.SPACING.SMALL</code><code>editor.ui.SPACING.MEDIUM</code><code>editor.ui.SPACING.LARGE</code>non-negative number, pixels<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.horizontal(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.vertical#editor.ui.vertical
---
---Layout container that places its children in a vertical column one after another
---@param props table Optional props: <code>children component[]</code>array of child components<code>padding string, number</code>empty space from the edges of the container to its children; either: <code>editor.ui.PADDING.NONE</code><code>editor.ui.PADDING.SMALL</code><code>editor.ui.PADDING.MEDIUM</code><code>editor.ui.PADDING.LARGE</code>non-negative number, pixels<code>spacing string, number</code>empty space between child components, defaults to <code>editor.ui.SPACING.MEDIUM</code>; either: <code>editor.ui.SPACING.NONE</code><code>editor.ui.SPACING.SMALL</code><code>editor.ui.SPACING.MEDIUM</code><code>editor.ui.SPACING.LARGE</code>non-negative number, pixels<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.vertical(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.grid#editor.ui.grid
---
---Layout container that places its children in a 2D grid
---@param props table Optional props: <code>children component[][]</code>array of arrays of child components<code>rows table[]</code>array of row option tables, separate configuration for each row:<code>grow boolean</code>determines if the row should grow to fill available space<code>columns table[]</code>array of column option tables, separate configuration for each column:<code>grow boolean</code>determines if the column should grow to fill available space<code>padding string, number</code>empty space from the edges of the container to its children; either: <code>editor.ui.PADDING.NONE</code><code>editor.ui.PADDING.SMALL</code><code>editor.ui.PADDING.MEDIUM</code><code>editor.ui.PADDING.LARGE</code>non-negative number, pixels<code>spacing string, number</code>empty space between child components, defaults to <code>editor.ui.SPACING.MEDIUM</code>; either: <code>editor.ui.SPACING.NONE</code><code>editor.ui.SPACING.SMALL</code><code>editor.ui.SPACING.MEDIUM</code><code>editor.ui.SPACING.LARGE</code>non-negative number, pixels<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.grid(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.separator#editor.ui.separator
---
---Thin line for visual content separation, by default horizontal and aligned to center
---@param props table Optional props: <code>orientation string</code>separator line orientation, <code>editor.ui.ORIENTATION.VERTICAL</code> or <code>editor.ui.ORIENTATION.HORIZONTAL</code>; either: <code>editor.ui.ORIENTATION.VERTICAL</code><code>editor.ui.ORIENTATION.HORIZONTAL</code><code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.separator(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.scroll#editor.ui.scroll
---
---Layout container that optionally shows scroll bars if child contents overflow the assigned bounds
---@param props table Required props: <code>content component</code>content component  Optional props: <code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.scroll(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.label#editor.ui.label
---
---Label intended for use with input components
---@param props table Optional props: <code>text string</code>the text<code>text_alignment string</code>text alignment within paragraph bounds; either: <code>editor.ui.TEXT_ALIGNMENT.LEFT</code><code>editor.ui.TEXT_ALIGNMENT.CENTER</code><code>editor.ui.TEXT_ALIGNMENT.RIGHT</code><code>editor.ui.TEXT_ALIGNMENT.JUSTIFY</code><code>color string</code>semantic color, defaults to <code>editor.ui.COLOR.TEXT</code>; either: <code>editor.ui.COLOR.TEXT</code><code>editor.ui.COLOR.HINT</code><code>editor.ui.COLOR.OVERRIDE</code><code>editor.ui.COLOR.WARNING</code><code>editor.ui.COLOR.ERROR</code><code>tooltip string</code>tooltip message, shown on hover<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.label(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.paragraph#editor.ui.paragraph
---
---A paragraph of text
---@param props table Optional props: <code>text string</code>the text<code>text_alignment string</code>text alignment within paragraph bounds; either: <code>editor.ui.TEXT_ALIGNMENT.LEFT</code><code>editor.ui.TEXT_ALIGNMENT.CENTER</code><code>editor.ui.TEXT_ALIGNMENT.RIGHT</code><code>editor.ui.TEXT_ALIGNMENT.JUSTIFY</code><code>color string</code>semantic color, defaults to <code>editor.ui.COLOR.TEXT</code>; either: <code>editor.ui.COLOR.TEXT</code><code>editor.ui.COLOR.HINT</code><code>editor.ui.COLOR.OVERRIDE</code><code>editor.ui.COLOR.WARNING</code><code>editor.ui.COLOR.ERROR</code><code>word_wrap boolean</code>determines if the lines of text are word-wrapped when they don't fit in the assigned bounds, defaults to true<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.paragraph(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.heading#editor.ui.heading
---
---A text heading
---@param props table Optional props: <code>text string</code>the text<code>text_alignment string</code>text alignment within paragraph bounds; either: <code>editor.ui.TEXT_ALIGNMENT.LEFT</code><code>editor.ui.TEXT_ALIGNMENT.CENTER</code><code>editor.ui.TEXT_ALIGNMENT.RIGHT</code><code>editor.ui.TEXT_ALIGNMENT.JUSTIFY</code><code>color string</code>semantic color, defaults to <code>editor.ui.COLOR.TEXT</code>; either: <code>editor.ui.COLOR.TEXT</code><code>editor.ui.COLOR.HINT</code><code>editor.ui.COLOR.OVERRIDE</code><code>editor.ui.COLOR.WARNING</code><code>editor.ui.COLOR.ERROR</code><code>word_wrap boolean</code>determines if the lines of text are word-wrapped when they don't fit in the assigned bounds, defaults to true<code>style string</code>heading style, defaults to <code>editor.ui.HEADING_STYLE.H3</code>; either: <code>editor.ui.HEADING_STYLE.H1</code><code>editor.ui.HEADING_STYLE.H2</code><code>editor.ui.HEADING_STYLE.H3</code><code>editor.ui.HEADING_STYLE.H4</code><code>editor.ui.HEADING_STYLE.H5</code><code>editor.ui.HEADING_STYLE.H6</code><code>editor.ui.HEADING_STYLE.DIALOG</code><code>editor.ui.HEADING_STYLE.FORM</code><code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.heading(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.icon#editor.ui.icon
---
---An icon from a predefined set
---@param props table Required props: <code>icon string</code>predefined icon name; either: <code>editor.ui.ICON.OPEN_RESOURCE</code><code>editor.ui.ICON.PLUS</code><code>editor.ui.ICON.MINUS</code><code>editor.ui.ICON.CLEAR</code>  Optional props: <code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.icon(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.button#editor.ui.button
---
---Button with a label and/or an icon
---@param props table Optional props: <code>on_pressed function</code>button press callback, will be invoked without arguments when the user presses the button<code>text string</code>the text<code>text_alignment string</code>text alignment within paragraph bounds; either: <code>editor.ui.TEXT_ALIGNMENT.LEFT</code><code>editor.ui.TEXT_ALIGNMENT.CENTER</code><code>editor.ui.TEXT_ALIGNMENT.RIGHT</code><code>editor.ui.TEXT_ALIGNMENT.JUSTIFY</code><code>icon string</code>predefined icon name; either: <code>editor.ui.ICON.OPEN_RESOURCE</code><code>editor.ui.ICON.PLUS</code><code>editor.ui.ICON.MINUS</code><code>editor.ui.ICON.CLEAR</code><code>enabled boolean</code>determines if the input component can be interacted with<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.button(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.check_box#editor.ui.check_box
---
---Check box with a label
---@param props table Optional props: <code>value boolean</code>determines if the checkbox should appear checked<code>on_value_changed function</code>change callback, will receive the new value<code>text string</code>the text<code>text_alignment string</code>text alignment within paragraph bounds; either: <code>editor.ui.TEXT_ALIGNMENT.LEFT</code><code>editor.ui.TEXT_ALIGNMENT.CENTER</code><code>editor.ui.TEXT_ALIGNMENT.RIGHT</code><code>editor.ui.TEXT_ALIGNMENT.JUSTIFY</code><code>issue table</code>issue related to the input; table with the following keys (all required):<code>severity string</code>either <code>editor.ui.ISSUE_SEVERITY.WARNING</code> or <code>editor.ui.ISSUE_SEVERITY.ERROR</code><code>message string</code>issue message, will be shown in a tooltip<code>tooltip string</code>tooltip message, shown on hover<code>enabled boolean</code>determines if the input component can be interacted with<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.check_box(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.select_box#editor.ui.select_box
---
---Dropdown select box with an array of options
---@param props table Optional props: <code>value any</code>selected value<code>on_value_changed function</code>change callback, will receive the selected value<code>options any[]</code>array of selectable options<code>to_string function</code>function that converts an item to a string, defaults to <code>tostring</code><code>issue table</code>issue related to the input; table with the following keys (all required):<code>severity string</code>either <code>editor.ui.ISSUE_SEVERITY.WARNING</code> or <code>editor.ui.ISSUE_SEVERITY.ERROR</code><code>message string</code>issue message, will be shown in a tooltip<code>tooltip string</code>tooltip message, shown on hover<code>enabled boolean</code>determines if the input component can be interacted with<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.select_box(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.string_field#editor.ui.string_field
---
---String input component based on a text field, reports changes on commit (<code>Enter</code> or focus loss)
---@param props table Optional props: <code>value any</code>value<code>on_value_changed function</code>value change callback, will receive the new value<code>issue table</code>issue related to the input; table with the following keys (all required):<code>severity string</code>either <code>editor.ui.ISSUE_SEVERITY.WARNING</code> or <code>editor.ui.ISSUE_SEVERITY.ERROR</code><code>message string</code>issue message, will be shown in a tooltip<code>tooltip string</code>tooltip message, shown on hover<code>enabled boolean</code>determines if the input component can be interacted with<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.string_field(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.integer_field#editor.ui.integer_field
---
---Integer input component based on a text field, reports changes on commit (<code>Enter</code> or focus loss)
---@param props table Optional props: <code>value any</code>value<code>on_value_changed function</code>value change callback, will receive the new value<code>issue table</code>issue related to the input; table with the following keys (all required):<code>severity string</code>either <code>editor.ui.ISSUE_SEVERITY.WARNING</code> or <code>editor.ui.ISSUE_SEVERITY.ERROR</code><code>message string</code>issue message, will be shown in a tooltip<code>tooltip string</code>tooltip message, shown on hover<code>enabled boolean</code>determines if the input component can be interacted with<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.integer_field(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.number_field#editor.ui.number_field
---
---Number input component based on a text field, reports changes on commit (<code>Enter</code> or focus loss)
---@param props table Optional props: <code>value any</code>value<code>on_value_changed function</code>value change callback, will receive the new value<code>issue table</code>issue related to the input; table with the following keys (all required):<code>severity string</code>either <code>editor.ui.ISSUE_SEVERITY.WARNING</code> or <code>editor.ui.ISSUE_SEVERITY.ERROR</code><code>message string</code>issue message, will be shown in a tooltip<code>tooltip string</code>tooltip message, shown on hover<code>enabled boolean</code>determines if the input component can be interacted with<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.number_field(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.dialog_button#editor.ui.dialog_button
---
---Dialog button shown in the footer of a dialog
---@param props table Required props: <code>text string</code>button text  Optional props: <code>result any</code>value returned by <code>editor.ui.show_dialog(...)</code> if this button is pressed<code>default boolean</code>if set, pressing <code>Enter</code> in the dialog will trigger this button<code>cancel boolean</code>if set, pressing <code>Escape</code> in the dialog will trigger this button<code>enabled boolean</code>determines if the button can be interacted with
---@return component value UI component
function editor.ui.dialog_button(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.dialog#editor.ui.dialog
---
---Dialog component, a top-level window component that can't be used as a child of other components
---@param props table Required props: <code>title string</code>OS dialog window title  Optional props: <code>header component</code>top part of the dialog, defaults to <code>editor.ui.heading({text = props.title})</code><code>content component</code>content of the dialog<code>buttons component[]</code>array of <code>editor.ui.dialog_button(...)</code> components, footer of the dialog. Defaults to a single Close button
---@return component value UI component
function editor.ui.dialog(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.show_dialog#editor.ui.show_dialog
---
---Show a modal dialog and await a result
---@param dialog component a component that resolves to <code>editor.ui.dialog(...)</code>
---@return any value dialog result, the value used as a <code>result</code> prop in a <code>editor.ui.dialog_button({...})</code> selected by the user, or <code>nil</code> if the dialog was closed and there was no <code>cancel = true</code> dialog button with <code>result</code> prop set
function editor.ui.show_dialog(dialog) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.component#editor.ui.component
---
---Convert a function to a UI component.
---The wrapped function may call any hooks functions (<code>editor.ui.use_*</code>), but on any function invocation, the hooks calls must be the same, and in the same order. This means that hooks should not be used inside loops and conditions or after a conditional return statement.
---The following props are supported automatically:<code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@param fn function function, will receive a single table of props when called
---@return function value decorated component function that may be invoked with a props table create component
function editor.ui.component(fn) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.external_file_field#editor.ui.external_file_field
---
---Input component for selecting files from the file system
---@param props table Optional props: <code>value string</code>file or directory path; resolved against project root if relative<code>on_value_changed function</code>value change callback, will receive the absolute path of a selected file/folder or nil if the field was cleared; even though the selector dialog allows selecting only files, it's possible to receive directories and non-existent file system entries using text field input<code>title string</code>OS window title<code>filters table[]</code>File filters, an array of filter tables, where each filter has following keys:<code>description string</code>string explaining the filter, e.g. <code>"Text files (.txt)"</code><code>extensions string[]</code>array of file extension patterns, e.g. <code>".txt"</code>, <code>"."</code> or <code>"game.project"</code><code>issue table</code>issue related to the input; table with the following keys (all required):<code>severity string</code>either <code>editor.ui.ISSUE_SEVERITY.WARNING</code> or <code>editor.ui.ISSUE_SEVERITY.ERROR</code><code>message string</code>issue message, will be shown in a tooltip<code>tooltip string</code>tooltip message, shown on hover<code>enabled boolean</code>determines if the input component can be interacted with<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.external_file_field(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.resource_field#editor.ui.resource_field
---
---Input component for selecting project resources
---@param props table Optional props: <code>value string</code>resource path (must start with <code>/</code>)<code>on_value_changed function</code>value change callback, will receive either resource path of a selected resource or nil when the field is cleared; even though the resource selector dialog allows filtering on resource extensions, it's possible to receive resources with other extensions and non-existent resources using text field input<code>title string</code>dialog title, defaults to <code>"Select Resource"</code><code>extensions string[]</code>if specified, restricts selectable resources in the dialog to specified file extensions; e.g. <code>{"collection", "go"}</code><code>issue table</code>issue related to the input; table with the following keys (all required):<code>severity string</code>either <code>editor.ui.ISSUE_SEVERITY.WARNING</code> or <code>editor.ui.ISSUE_SEVERITY.ERROR</code><code>message string</code>issue message, will be shown in a tooltip<code>tooltip string</code>tooltip message, shown on hover<code>enabled boolean</code>determines if the input component can be interacted with<code>alignment string</code>alignment of the component content within its assigned bounds, defaults to <code>editor.ui.ALIGNMENT.TOP_LEFT</code>; either: <code>editor.ui.ALIGNMENT.TOP_LEFT</code><code>editor.ui.ALIGNMENT.TOP</code><code>editor.ui.ALIGNMENT.TOP_RIGHT</code><code>editor.ui.ALIGNMENT.LEFT</code><code>editor.ui.ALIGNMENT.CENTER</code><code>editor.ui.ALIGNMENT.RIGHT</code><code>editor.ui.ALIGNMENT.BOTTOM_LEFT</code><code>editor.ui.ALIGNMENT.BOTTOM</code><code>editor.ui.ALIGNMENT.BOTTOM_RIGHT</code><code>grow boolean</code>determines if the component should grow to fill available space in a <code>horizontal</code> or <code>vertical</code> layout container<code>row_span integer</code>how many rows the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.<code>column_span integer</code>how many columns the component spans inside a grid container, must be positive. This prop is only useful for components inside a <code>grid</code> container.
---@return component value UI component
function editor.ui.resource_field(props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.show_external_file_dialog#editor.ui.show_external_file_dialog
---
---Show a modal OS file selection dialog and await a result
---@param opts table|nil <code>path string</code>initial file or directory path used by the dialog; resolved against project root if relative<code>title string</code>OS window title<code>filters table[]</code>File filters, an array of filter tables, where each filter has following keys:<code>description string</code>string explaining the filter, e.g. <code>"Text files (*.txt)"</code><code>extensions string[]</code>array of file extension patterns, e.g. <code>"*.txt"</code>, <code>"*.*"</code> or <code>"game.project"</code>
---@overload fun(): string|nil
---@return string|nil value either absolute file path or nil if user canceled file selection
function editor.ui.show_external_file_dialog(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.show_external_directory_dialog#editor.ui.show_external_directory_dialog
---
---Show a modal OS directory selection dialog and await a result
---@param opts table|nil <code>path string</code>initial file or directory path used by the dialog; resolved against project root if relative<code>title string</code>OS window title
---@overload fun(): string|nil
---@return string|nil value either absolute directory path or nil if user canceled directory selection
function editor.ui.show_external_directory_dialog(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.show_resource_dialog#editor.ui.show_resource_dialog
---
---Show a modal resource selection dialog and await a result
---@param opts table|nil <code>extensions string[]</code>if specified, restricts selectable resources in the dialog to specified file extensions; e.g. <code>{"collection", "go"}</code><code>selection string</code>either <code>"single"</code> or <code>"multiple"</code>, defaults to <code>"single"</code><code>title string</code>dialog title, defaults to <code>"Select Resource"</code>
---@overload fun(): string|string[
---@return string|string[ value |nil] if user made no selection, returns <code>nil</code>. Otherwise, if selection mode is <code>"single"</code>, returns selected resource path; otherwise returns a non-empty array of selected resource paths.
function editor.ui.show_resource_dialog(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.use_state#editor.ui.use_state
---
---A hook that adds local state to the component.
---See <code>editor.ui.component</code> for hooks caveats and rules. If any of the arguments to <code>use_state</code> change during a component refresh (checked with <code>==</code>), the current state will be reset to the initial one.
---@param init any|function local state initializer, either initial data structure or function that produces the data structure
---@param ... ...any|nil used when <code>init</code> is a function, the args are passed to the initializer function
---@overload fun(init: any|function): any, function
---@return any state current local state, starts with initial state, then may be changed using the returned <code>set_state</code> function
---@return function set_state function that changes the local state and causes the component to refresh. The function may be used in 2 ways:                                                    to set the state to some other data structure: pass the data structure as a value                           to replace the state using updater function: pass a function to <code>set_state</code> — it will be invoked with the current state, as well as with the rest of the arguments passed to <code>set_state</code> after the updater function. The state will be set to the value returned from the updater function                         
function editor.ui.use_state(init, ...) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.ui.use_memo#editor.ui.use_memo
---
---A hook that caches the result of a computation between re-renders.
---See <code>editor.ui.component</code> for hooks caveats and rules. If any of the arguments to <code>use_memo</code> change during a component refresh (checked with <code>==</code>), the value will be recomputed.
---@param compute function function that will be used to compute the cached value
---@param ... ...any|nil args to the computation function
---@overload fun(compute: function): ...any
---@return ...any values all returned values of the compute function
function editor.ui.use_memo(compute, ...) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.get#editor.prefs.get
---
---Get preference value
---The schema for the preference value should be defined beforehand.
---@param key string dot-separated preference key path
---@return any value current pref value or default if a schema for the key path exists, nil otherwise
function editor.prefs.get(key) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.is_set#editor.prefs.is_set
---
---Check if preference value is explicitly set
---The schema for the preference value should be defined beforehand.
---@param key string dot-separated preference key path
---@return boolean value flag indicating if the value is explicitly set
function editor.prefs.is_set(key) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.set#editor.prefs.set
---
---Set preference value
---The schema for the preference value should be defined beforehand.
---@param key string dot-separated preference key path
---@param value any new pref value to set
function editor.prefs.set(key, value) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.boolean#editor.prefs.schema.boolean
---
---boolean schema
---@param opts table|nil Optional opts: <code>default boolean</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@overload fun(): schema
---@return schema value Prefs schema
function editor.prefs.schema.boolean(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.string#editor.prefs.schema.string
---
---string schema
---@param opts table|nil Optional opts: <code>default string</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@overload fun(): schema
---@return schema value Prefs schema
function editor.prefs.schema.string(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.keyword#editor.prefs.schema.keyword
---
---keyword schema
---A keyword is a short string that is interned within the editor runtime, useful e.g. for identifiers
---@param opts table|nil Optional opts: <code>default string</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@overload fun(): schema
---@return schema value Prefs schema
function editor.prefs.schema.keyword(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.integer#editor.prefs.schema.integer
---
---integer schema
---@param opts table|nil Optional opts: <code>default integer</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@overload fun(): schema
---@return schema value Prefs schema
function editor.prefs.schema.integer(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.number#editor.prefs.schema.number
---
---floating-point number schema
---@param opts table|nil Optional opts: <code>default number</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@overload fun(): schema
---@return schema value Prefs schema
function editor.prefs.schema.number(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.array#editor.prefs.schema.array
---
---array schema
---@param opts table Required opts: <code>item schema</code>array item schema  Optional opts: <code>default item[]</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@return schema value Prefs schema
function editor.prefs.schema.array(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.set#editor.prefs.schema.set
---
---set schema
---Set is represented as a lua table with <code>true</code> values
---@param opts table Required opts: <code>item schema</code>set item schema  Optional opts: <code>default table&lt;item, true&gt;</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@return schema value Prefs schema
function editor.prefs.schema.set(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.object#editor.prefs.schema.object
---
---heterogeneous object schema
---@param opts table Required opts: <code>properties table&lt;string, schema&gt;</code>a table from property key (string) to value schema  Optional opts: <code>default table</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@return schema value Prefs schema
function editor.prefs.schema.object(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.object_of#editor.prefs.schema.object_of
---
---homogeneous object schema
---@param opts table Required opts: <code>key schema</code>table key schema<code>val schema</code>table value schema  Optional opts: <code>default table</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@return schema value Prefs schema
function editor.prefs.schema.object_of(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.enum#editor.prefs.schema.enum
---
---enum value schema
---@param opts table Required opts: <code>values any[]</code>allowed values, must be scalar (nil, boolean, number or string)  Optional opts: <code>default any</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@return schema value Prefs schema
function editor.prefs.schema.enum(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.prefs.schema.tuple#editor.prefs.schema.tuple
---
---tuple schema
---A tuple is a fixed-length array where each item has its own defined type
---@param opts table Required opts: <code>items schema[]</code>schemas for the items  Optional opts: <code>default any[]</code>default value<code>scope string</code>preference scope; either: <code>editor.prefs.SCOPE.GLOBAL</code>: same preference value is used in every project on this computer<code>editor.prefs.SCOPE.PROJECT</code>: a separate preference value per project
---@return schema value Prefs schema
function editor.prefs.schema.tuple(opts) end

---Docs: https://defold.com/ref/stable/editor/?q=http.request#http.request
---
---Perform an HTTP request
---@param url string request URL
---@param opts table|nil Additional request options, a table with the following keys:<code>method string</code>request method, defaults to <code>"GET"</code><code>headers table</code>request headers, a table with string keys and values<code>body string</code>request body<code>as string</code>Response body converter, either <code>"string"</code> or <code>"json"</code>
---@overload fun(url: string): table
---@return table response HTTP response, a table with the following keys:<code>status integer</code>response code<code>headers table</code>response headers, a table where each key is a lower-cased string, and each value is either a string or an array of strings if the header was repeated<code>body string, any, nil</code>response body, present only when <code>as</code> option was provided, either a string or a parsed json value
function http.request(url, opts) end

---Docs: https://defold.com/ref/stable/editor/?q=json.decode#json.decode
---
---Decode JSON string to Lua value
---@param json string json data
---@param options table|nil A table with the following keys:<code>all boolean</code>if <code>true</code>, decodes all json values in a string and returns an array
---@overload fun(json: string)
function json.decode(json, options) end

---Docs: https://defold.com/ref/stable/editor/?q=json.encode#json.encode
---
---Encode Lua value to JSON string
---@param value any any lua value that may be represented as JSON
function json.encode(value) end

---Docs: https://defold.com/ref/stable/editor/?q=pprint#pprint
---
---Pretty-print a Lua value
---@param value any any lua value to pretty-print
function pprint(value) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.assoc#editor.bundle.assoc
---
---Immutably set a key to value in a table
---@param table table the table
---@param key any the key
---@param value any the value
---@return table table New table if it should be changed by assoc, or the input table otherwise
function editor.bundle.assoc(table, key, value) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.assoc_in#editor.bundle.assoc_in
---
---Immutably set a value to a nested path in a table
---@param table table the table
---@param keys any[ ] the keys
---@param value any the value
---@return table table New table if it should be changed by assoc_in, or the input table otherwise
function editor.bundle.assoc_in(table, keys, value) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.make_to_string_lookup#editor.bundle.make_to_string_lookup
---
---Make stringifier function that first performs the label lookup in a provided table
---@param table table table from values to their corresponding string representation
---@return function to_string stringifier function
function editor.bundle.make_to_string_lookup(table) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.select_box#editor.bundle.select_box
---
---Helper function for creating a select box component
---@param config table config table
---@param set_config function config setter
---@param key string config key for the selected value
---@param options any[ ] select box options
---@param to_string function option stringifier
---@param rest_props table|nil extra props for <code>editor.ui.select_box</code>
---@overload fun(config: table, set_config: function, key: string, options: any[, to_string: function): component
---@return component select_box UI component
function editor.bundle.select_box(config, set_config, key, options, to_string, rest_props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.check_box#editor.bundle.check_box
---
---Helper function for creating a check box component
---@param config table config table
---@param set_config function config setter
---@param key string config key for the selected value
---@param text string check box label text
---@param rest_props table|nil extra props for <code>editor.ui.check_box</code>
---@overload fun(config: table, set_config: function, key: string, text: string): component
---@return component check_box UI component
function editor.bundle.check_box(config, set_config, key, text, rest_props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.set_element_check_box#editor.bundle.set_element_check_box
---
---Helper function for creating a check box for an enum value of set config key
---@param config table config map with common boolean keys
---@param set_config function config setter
---@param key string config key for the set
---@param element string enum value in the set
---@param text string check box label text
---@param error string|nil error message
---@overload fun(config: table, set_config: function, key: string, element: string, text: string): component
---@return component check_box UI component
function editor.bundle.set_element_check_box(config, set_config, key, element, text, error) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.external_file_field#editor.bundle.external_file_field
---
---Helper function for creating an external file field component
---@param config table config map with common boolean keys
---@param set_config function config setter
---@param key string config key for the set
---@param error string|nil error message
---@param rest_props table|nil extra props for <code>editor.ui.external_file_field</code>
---@overload fun(config: table, set_config: function, key: string): component
---@overload fun(config: table, set_config: function, key: string, error: string|nil): component
---@return component external_file_field UI component
function editor.bundle.external_file_field(config, set_config, key, error, rest_props) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.dialog#editor.bundle.dialog
---
---Helper function for creating a bundle dialog component
---@param heading string dialog heading text
---@param config table config map with common boolean keys
---@param hint string|nil dialog hint text
---@param error string|nil dialog error text
---@param rows component[ []] grid rows of UI elements, dialog content
---@return component dialog UI component
function editor.bundle.dialog(heading, config, hint, error, rows) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.grid_row#editor.bundle.grid_row
---
---Return a 2-element array that represents a single grid row in a bundle dialog
---@param text string|nil optional string label
---@param content component|component[ ] either a single UI component, or an array of components (will be laid out vertically)
---@return component[ row ] a single grid row
function editor.bundle.grid_row(text, content) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.desktop_variant_grid_row#editor.bundle.desktop_variant_grid_row
---
---Create a grid row for the desktop variant setting
---@param config table config table with <code>variant</code> key
---@param set_config function config setter
---@return component[ row ] grid row
function editor.bundle.desktop_variant_grid_row(config, set_config) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.common_variant_grid_row#editor.bundle.common_variant_grid_row
---
---Create a grid row for the common variant setting
---@param config table config map with <code>variant</code> key
---@param set_config function config setter
---@return component[ row ] grid row
function editor.bundle.common_variant_grid_row(config, set_config) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.texture_compression_grid_row#editor.bundle.texture_compression_grid_row
---
---Create a grid row for the texture compression setting
---@param config table config map with <code>texture_compression</code> key
---@param set_config function config setter
---@return component[ row ] grid row
function editor.bundle.texture_compression_grid_row(config, set_config) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.check_boxes_grid_row#editor.bundle.check_boxes_grid_row
---
---Create a grid row for the common boolean settings
---@param config table config map with common boolean keys
---@param set_config function config setter
---@return component[ row ] grid row
function editor.bundle.check_boxes_grid_row(config, set_config) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.config#editor.bundle.config
---
---Get bundle config, optionally showing a dialog to edit the config
---@param requested_dialog boolean whether the user explicitly requested a dialog
---@param prefs_key string preference key used for loading the bundle config
---@param dialog_component component UI component for the dialog, will receive <code>config</code> and (optional) <code>errors</code> props
---@param errors_fn function|nil error checking predicate, takes config as an argument; if returns truthy value, it will be passed as a prop to <code>dialog_component</code>
---@overload fun(requested_dialog: boolean, prefs_key: string, dialog_component: component): any
---@return any config 
function editor.bundle.config(requested_dialog, prefs_key, dialog_component, errors_fn) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.output_directory#editor.bundle.output_directory
---
---Get bundle output directory, optionally showing a directory selection dialog
---@param requested_dialog boolean whether the user explicitly requested a dialog
---@param output_subdir string output subdir, usually a platform name
function editor.bundle.output_directory(requested_dialog, output_subdir) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.create#editor.bundle.create
---
---Create bob bundle
---@param config table bundle config
---@param output_directory string bundle output directory
---@param extra_bob_opts table extra bob opts, presumably produced from config
function editor.bundle.create(config, output_directory, extra_bob_opts) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.command#editor.bundle.command
---
---Create bundle command definition
---@param label string Command label, as presented in the UI
---@param id string Command id, e.g. <code>"bundle-my-platform"</code>, used for re-bundling
---@param fn function bundle function, will receive a <code>requested_dialog</code> boolean argument
---@param rest table|nil extra keys for the command definition, e.g. <code>active</code>
---@overload fun(label: string, id: string, fn: function)
function editor.bundle.command(label, id, fn, rest) end

---Docs: https://defold.com/ref/stable/editor/?q=editor.bundle.config_schema#editor.bundle.config_schema
---
---Helper function for constructing prefs schema for new bundle dialogs
---@param variant_schema schema bundle variant schema
---@param properties table|nil extra config properties
---@overload fun(variant_schema: schema): schema
---@return schema schema full bundle schema, defines a project-scoped object schema with the following keys:<code>variant</code>the provided variant schema<code>texture_compression string</code>either <code>enabled</code>, <code>disabled</code> or <code>editor</code><code>with_symbols boolean</code><code>build_report boolean</code><code>liveupdate boolean</code><code>contentless boolean</code>
function editor.bundle.config_schema(variant_schema, properties) end

---Editor platform id.
---A <code>string</code>, either:
---- <code>"x86_64-win32"</code>
---- <code>"x86_64-macos"</code>
---- <code>"arm64-macos"</code>
---- <code>"x86_64-linux"</code>
editor.platform = nil

---A string, version name of Defold
editor.version = nil

---A string, SHA1 of Defold engine
editor.engine_sha1 = nil

---A string, SHA1 of Defold editor
editor.editor_sha1 = nil

---<code>"left"</code>
editor.ui.TEXT_ALIGNMENT.LEFT = nil

---<code>"center"</code>
editor.ui.TEXT_ALIGNMENT.CENTER = nil

---<code>"right"</code>
editor.ui.TEXT_ALIGNMENT.RIGHT = nil

---<code>"justify"</code>
editor.ui.TEXT_ALIGNMENT.JUSTIFY = nil

---<code>"text"</code>
editor.ui.COLOR.TEXT = nil

---<code>"hint"</code>
editor.ui.COLOR.HINT = nil

---<code>"override"</code>
editor.ui.COLOR.OVERRIDE = nil

---<code>"warning"</code>
editor.ui.COLOR.WARNING = nil

---<code>"error"</code>
editor.ui.COLOR.ERROR = nil

---<code>"top-left"</code>
editor.ui.ALIGNMENT.TOP_LEFT = nil

---<code>"top"</code>
editor.ui.ALIGNMENT.TOP = nil

---<code>"top-right"</code>
editor.ui.ALIGNMENT.TOP_RIGHT = nil

---<code>"left"</code>
editor.ui.ALIGNMENT.LEFT = nil

---<code>"center"</code>
editor.ui.ALIGNMENT.CENTER = nil

---<code>"right"</code>
editor.ui.ALIGNMENT.RIGHT = nil

---<code>"bottom-left"</code>
editor.ui.ALIGNMENT.BOTTOM_LEFT = nil

---<code>"bottom"</code>
editor.ui.ALIGNMENT.BOTTOM = nil

---<code>"bottom-right"</code>
editor.ui.ALIGNMENT.BOTTOM_RIGHT = nil

---<code>"vertical"</code>
editor.ui.ORIENTATION.VERTICAL = nil

---<code>"horizontal"</code>
editor.ui.ORIENTATION.HORIZONTAL = nil

---<code>"open-resource"</code>
editor.ui.ICON.OPEN_RESOURCE = nil

---<code>"plus"</code>
editor.ui.ICON.PLUS = nil

---<code>"minus"</code>
editor.ui.ICON.MINUS = nil

---<code>"clear"</code>
editor.ui.ICON.CLEAR = nil

---<code>"h1"</code>
editor.ui.HEADING_STYLE.H1 = nil

---<code>"h2"</code>
editor.ui.HEADING_STYLE.H2 = nil

---<code>"h3"</code>
editor.ui.HEADING_STYLE.H3 = nil

---<code>"h4"</code>
editor.ui.HEADING_STYLE.H4 = nil

---<code>"h5"</code>
editor.ui.HEADING_STYLE.H5 = nil

---<code>"h6"</code>
editor.ui.HEADING_STYLE.H6 = nil

---<code>"dialog"</code>
editor.ui.HEADING_STYLE.DIALOG = nil

---<code>"form"</code>
editor.ui.HEADING_STYLE.FORM = nil

---<code>"warning"</code>
editor.ui.ISSUE_SEVERITY.WARNING = nil

---<code>"error"</code>
editor.ui.ISSUE_SEVERITY.ERROR = nil

---<code>"none"</code>
editor.ui.PADDING.NONE = nil

---<code>"small"</code>
editor.ui.PADDING.SMALL = nil

---<code>"medium"</code>
editor.ui.PADDING.MEDIUM = nil

---<code>"large"</code>
editor.ui.PADDING.LARGE = nil

---<code>"none"</code>
editor.ui.SPACING.NONE = nil

---<code>"small"</code>
editor.ui.SPACING.SMALL = nil

---<code>"medium"</code>
editor.ui.SPACING.MEDIUM = nil

---<code>"large"</code>
editor.ui.SPACING.LARGE = nil

---<code>"global"</code>
editor.prefs.SCOPE.GLOBAL = nil

---<code>"project"</code>
editor.prefs.SCOPE.PROJECT = nil

---Error message the signifies bundle abort that is not an error
editor.bundle.abort_message = nil

---prefs schema for desktop bundle variants
editor.bundle.desktop_variant_schema = nil

---prefs schema for common bundle variants
editor.bundle.common_variant_schema = nil

