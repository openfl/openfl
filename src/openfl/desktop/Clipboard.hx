package openfl.desktop;

#if !flash
import openfl.Vector;
import openfl.display.BitmapData;
import openfl.geom.Point;
import openfl.utils.ByteArray;
import openfl.utils.Function;
import openfl.utils.Object;
import openfl.utils._internal.AMFReader;
import openfl.utils._internal.AMFWriter;
#if (lime && sys && (!flash_doc_gen || air_doc_gen))
import openfl.filesystem.File;
#end
#if lime
import lime.app.Application;
import lime.system.Clipboard as LimeClipboard;
#end
#if (lime >= "8.4.0")
import lime.graphics.Image;
import lime.system.ClipboardFormat as LimeClipboardFormat;
import lime.ui.DragData;
#end

/**
	The Clipboard class provides a container for transferring data and objects
	through the clipboard. The operating system clipboard can be accessed
	through the static `generalClipboard` property.
	A Clipboard object can contain the same information in more than one
	format. By supplying information in multiple formats, you increase the
	chances that another application will be able to use that information. Add
	data to a Clipboard object with the `setData()` or `setDataHandler()`
	method.

	The standard formats are:

	* BITMAP_FORMAT: a BitmapData object (AIR only)
	* FILE_LIST_FORMAT: an array of File objects (AIR only)
	* HTML_FORMAT: HTML-formatted string data
	* TEXT_FORMAT: string data
	* RICH_TEXT_FORMAT: a ByteArray containing Rich Text Format data
	* URL_FORMAT: a URL string (AIR only)

	These constants for the names of the standard formats are defined in the
	ClipboardFormats class.

	When a transfer to or from the operating system occurs, the standard
	formats are automatically translated between Haxe data types and
	the native operating system clipboard types.

	You can use application-defined formats to add Haxe objects to a
	Clipboard object. If an object is serializable, both a reference and a
	clone of the object can be made available. Object references are valid
	only within the originating application.

	When it is computationally expensive to convert the information to be
	transferred into a particular format, you can supply the name of a
	function that performs the conversion. The function is called if and only
	if that format is read by the receiving component or application. Add a
	deferred rendering function to a Clipboard object with the
	`setDataHandler()` method. Note that in some cases, the operating system
	calls the function before a drop occurs. For example, when you use a
	handler function to provide the data for a file dragged from an AIR
	application to the file system, the operating system calls the data
	handler function as soon as the drag gesture leaves the AIR
	application - typically resulting in an undesireable pause as the file
	data is downloaded or created.

	_OpenFL target support:_ Within the application, a Clipboard object holds
	every format but `ClipboardFormats.FILE_PROMISE_LIST_FORMAT`, which only AIR
	supports, and `ClipboardFormats.FILE_LIST_FORMAT` where there is no File
	class. ClipboardFormats tells which formats the general clipboard and a drag
	share with other applications. Formats of an application's own are not
	shared with others. Only text, numbers, arrays, anonymous objects, dates and
	ByteArrays have a clone; of any other object the original is available.

	**Note for AIR applications:** The clipboard object referenced by the
	event objects dispatched for HTML drag-and-drop and copy-and-paste events
	are not the same type as the AIR Clipboard object. The JavaScript
	clipboard object is described in the AIR developer's guide.

	**Note for Flash Player applications:** In Flash Player 10, a paste
	operation from the clipboard first requires a user event (such as a
	keyboard shortcut for the Paste command or a mouse click on the Paste
	command in a context menu). `Clipboard.getData()` will return the contents
	of the clipboard only if the InteractiveObject has received and is acting
	on a paste event. Calling `Clipboard.getData()` under any other
	circumstances will be unsuccessful. The same restriction applies in AIR
	for content outside the application sandbox.

	On Linux, clipboard data does not persist when an AIR application closes.

	@see [Copy and paste](https://books.openfl.org/openfl-developers-guide/copy-and-paste/)
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Clipboard
{
	/**
		The operating system clipboard.
		Any data pasted to the system clipboard is available to other
		applications. This may include insecure remote code running in a web
		browser.

		**Note:** In Flash Player 10 applications, a paste operation from the
		clipboard first requires a user event (such as a keyboard shortcut for
		the Paste command or a mouse click on the Paste command in a context
		menu). `Clipboard.getData()` will return the contents of the clipboard
		only if the InteractiveObject has received and is acting on a paste
		event. Calling `Clipboard.getData()` under any other circumstances
		will be unsuccessful. The same restriction applies in AIR for content
		outside the application sandbox.

		The `generalClipboard` object is created automatically. You cannot
		assign another instance of a Clipboard to this property. Instead, you
		use the `getData()` and `setData()` methods to read and write data to
		the existing object.

		You should always clear the clipboard before writing new data to it to
		ensure that old data in all formats is erased.

		The `generalClipboard` object cannot be passed to the AIR
		NativeDragManager. Create a new Clipboard object for native
		drag-and-drop operations in an AIR application.
	**/
	public static var generalClipboard(get, never):Clipboard;

	@:noCompletion private static var __generalClipboard:Clipboard;

	/**
		An array of strings containing the names of the data formats available
		in this Clipboard object.
		String constants for the names of the standard formats are defined in
		the ClipboardFormats class. Other, application-defined, strings may
		also be used as format names to transfer data as an object.
	**/
	public var formats(get, never):Array<ClipboardFormats>;

	/**
		Whether this Clipboard object takes data in the
		`ClipboardFormats.FILE_PROMISE_LIST_FORMAT` format (AIR only).

		_OpenFL target support:_ Always `false`, except when targeting AIR.
	**/
	public var supportsFilePromise(get, never):Bool;

	// In the order their formats were first set, which is the order of the formats property
	@:noCompletion private var __items:Array<ClipboardItem>;
	@:noCompletion private var __systemClipboard:Bool;

	// Whether the general clipboard's items are what this application put there, and what identified them on the
	// system's clipboard, which tells when another application has replaced them
	@:noCompletion private var __owned:Bool;
	#if !(js && html5)
	@:noCompletion private var __written:String;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperty(Clipboard, "generalClipboard", {
			get: function()
			{
				return Clipboard.get_generalClipboard();
			}
		});
		untyped global.Object.defineProperty(Clipboard.prototype, "formats", {
			get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_formats (); }")
		});
		untyped global.Object.defineProperty(Clipboard.prototype, "supportsFilePromise", {
			get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_supportsFilePromise (); }")
		});
	}
	#end

	/**
		Creates an empty Clipboard object, for the data of a drag and drop
		operation (AIR only).

		Use the `generalClipboard` property for the operating system's
		clipboard.
	**/
	public function new()
	{
		__items = [];
		__systemClipboard = false;
		__owned = false;
	}

	/**
		Deletes all data representations from this Clipboard object.

		@throws SecurityError Call to generalClipboard.clear() is not
							  permitted in this context. In Flash Player, you
							  can only call this method successfully during
							  the processing of a user event (as in a key
							  press or mouse click). In AIR, this restriction
							  only applies to content outside of the
							  application security sandbox.
	**/
	public function clear():Void
	{
		__items = [];

		#if lime
		if (__systemClipboard)
		{
			#if (js && html5)
			if (Application.current == null) return __own();
			#end

			#if (lime >= "8.4.0")
			LimeClipboard.clear();
			#else
			LimeClipboard.text = null;
			#end

			__own();
		}
		#end
	}

	/**
		Deletes the data representation for the specified format.

		@param format The data format to remove.
		@throws SecurityError Call to generalClipboard.clearData() is not
							  permitted in this context. In Flash Player, you
							  can only call this method successfully during
							  the processing of a user event (as in a key
							  press or mouse click). In AIR, this restriction
							  only applies to content outside of the
							  application security sandbox.
	**/
	public function clearData(format:ClipboardFormats):Void
	{
		__update();

		var item = __getItem(format);
		if (item == null) return;

		__items.remove(item);

		#if lime
		if (__systemClipboard && ClipboardItem.isStandard(format))
		{
			// The system's clipboard is only ever replaced as a whole, so what else it holds is put there again. It is
			// read first, as clearing it would lose what other applications put there
			for (item in __items)
			{
				item.read();
			}

			var items = __items;
			clear();
			__items = items;

			for (item in items)
			{
				__write(item);
			}
		}
		#end
	}

	/**
		Gets the clipboard data if data in the specified format is present.
		Flash Player requires that the `getData()` be called in a `paste`
		event handler. In AIR, this restriction only applies to content
		outside of the application security sandbox.

		When a standard data format is accessed, the data is returned as a new
		object of the corresponding Flash data type.

		When an application-defined format is accessed, the value of the
		`transferMode` parameter determines whether a reference to the
		original object or an anonymous object containing a serialized copy of
		the original object is returned. When an `originalPreferred` or
		`clonePreferred` mode is specified, Flash Player or AIR returns the
		alternate version if the preferred version is not available. When an
		`originalOnly` or `cloneOnly` mode is specified, Flash Player or AIR
		returns `null` if the requested version is not available.

		@param format       The data format to return. The format string can
							contain one of the standard names defined in the
							ClipboardFormats class, or an application-defined
							name.
		@param transferMode Specifies whether to return a reference or
							serialized copy when an application-defined data
							format is accessed. The value must be one of the
							names defined in the ClipboardTransferMode class.
							This value is ignored for the standard data
							formats; a copy is always returned.
		@return An object of the type corresponding to the data format.
		@throws Error                 `transferMode` is not one of the names
									  defined in the ClipboardTransferMode
									  class.
		@throws IllegalOperationError The Clipboard object requested is no
									  longer in scope (AIR only).
		@throws SecurityError         Reading from or writing to the clipboard
									  is not permitted in this context. In
									  Flash Player, you can only call this
									  method successfully during the
									  processing of a `paste` event. In AIR,
									  this restriction only applies to content
									  outside of the application security
									  sandbox.
	**/
	public function getData(format:ClipboardFormats, transferMode:ClipboardTransferMode = null):Object
	{
		__update();

		var item = __getItem(format);

		if (item == null)
		{
			// AIR has no null for this format, but a list without promises
			var promises:Array<Dynamic> = [];
			return format == FILE_PROMISE_LIST_FORMAT ? promises : null;
		}

		#if ((lime >= "8.4.0") && !(js && html5))
		if (__systemClipboard && format == BITMAP_FORMAT && LimeClipboard.hasFormat(LimeClipboardFormat.IMAGE))
		{
			// Another application's picture looks like this one's from outside, so it is always read again
			item = ClipboardItem.fromSystemFormat(format);
		}
		#end

		return item.getData(transferMode);
	}

	/**
		Checks whether data in the specified format exists in this Clipboard
		object.
		Use the constants in the ClipboardFormats class to reference the
		standard format names.

		@param format The format type to check.
		@return `true`, if data in the specified format is present.
		@throws IllegalOperationError The Clipboard object requested is no
									  longer in scope.
		@throws SecurityError         Reading from or writing to the clipboard
									  is not permitted in this context.
	**/
	public function hasFormat(format:ClipboardFormats):Bool
	{
		__update();
		return __getItem(format) != null;
	}

	/**
		Adds a representation of the information to be transferred in the
		specified data format.
		In the application sandbox of Adobe AIR, `setData()` can be called
		anytime. In other contexts, `setData()` can only be called in response
		to a user-generated event such as a key press or mouse click.

		Different representations of the same information can be added to the
		clipboard as different formats, which increases the ability of other
		components or applications to make use of the available data. For
		example, an image could be added as bitmap data for use by image
		editing applications, as a URL, and as an encoded PNG file for
		transfer to the native file system.

		The data parameter must be the appropriate data type for the specified
		format:

		| Format | Type | Description |
		| --- | --- | --- |
		| `ClipboardFormats.TEXT_FORMAT` | `String` | string data |
		| `ClipboardFormats.HTML_FORMAT` | `String` | HTML string data |
		| `ClipboardFormats.URL_FORMAT` | `String` | URL string (AIR only) |
		| `ClipboardFormats.RICH_TEXT_FORMAT` | `ByteArray` | Rich Text Format data |
		| `ClipboardFormats.BITMAP_FORMAT` | `BitmapData` | bitmap data (AIR only) |
		| `ClipboardFormats.FILE_LIST_FORMAT` | array of `File` | an array of files (AIR only) |
		| Custom format name | any | object reference and serialized clone |

		Custom format names cannot begin with "air:" or "flash:". To prevent
		name collisions when using custom formats, you may want to use your
		application ID or a package name as a prefix to the format, such as
		"com.example.applicationName.dataPacket".

		When transferring within or between applications, the `serializable`
		parameter determines whether both a reference and a copy are
		available, or whether only a reference to an object is available. Set
		`serializable` to `true` to make both the reference and a copy of the
		data object available. Set `serializable` to `false` to make only the
		object reference available. Object references are valid only within
		the current application so setting `serializable` to `false` also
		means that the data in that format is not available to other Flash
		Player or AIR applications. A component can choose to get the
		reference or the copy of the object by setting the appropriate
		clipboard transfer mode when accessing the data for that format.

		**Note:** The standard formats are always converted to native formats
		when data is pasted or dragged outside a supported application, so the
		value of the `serializable` parameter does not affect the availability
		of data in the standard formats to non-Flash-based applications.

		To defer rendering of the data for a format, use the
		`setDataHandler()` method instead. If both the `setData()` and the
		`setDataHandler()` methods are used to add a data representation with
		the same format name, then the handler function will never be called.

		**Note:** On Mac OS, when you set the `format` parameter to
		`ClipboardFormats.URL_FORMAT`, the URL is transferred only if it is a
		valid URL. Otherwise, the Clipboard object is emptied (and calling
		`getData()` returns `null`).

		@param format       The format of the data.
		@param data         The information to add.
		@param serializable Specify `true` for objects that can be serialized
							(and deserialized).
		@return `true` if the data was succesfully set; `false` otherwise. In
				Flash Player, returns `false` when `format` is an unsupported
				member of ClipboardFormats. (Flash Player does not support
				`ClipboardFormats.URL_FORMAT`,
				`ClipboardFormats.FILE_LIST_FORMAT`,
				`ClipboardFormats.FILE_PROMISE_LIST_FORMAT`, or
				`ClipboardFormats.BITMAP_FORMAT`). Where Flash throws an error,
				for a `format` that is `null` and for data that is not of the
				format's type, it is `false` too. `null` as the data of a text
				format empties that format.
		@throws IllegalOperationError The Clipboard object requested is no
									  longer in scope (which can occur with
									  clipboards created for drag-and-drop
									  operations).
		@throws SecurityError         Reading from or writing to the clipboard
									  is not permitted in this context. In
									  Flash Player, you can only call this
									  method successfully during the
									  processing of a user event (as in a key
									  press or mouse click). In AIR, this
									  restriction only applies to content
									  outside of the application security
									  sandbox.
	**/
	public function setData(format:ClipboardFormats, data:Object, serializable:Bool = true):Bool
	{
		if (format == null) return false;

		if (data == null)
		{
			// Flash throws an error. Here it empties a text format.
			var isText = format == HTML_FORMAT || format == RICH_TEXT_FORMAT || format == TEXT_FORMAT;
			if (isText) clearData(format);
			return isText;
		}

		if (!ClipboardItem.isSupported(format) || !ClipboardItem.accepts(format, data)) return false;

		var item = new ClipboardItem(format, serializable);
		if (!item.setData(data)) return true;

		__setItem(item);
		return true;
	}

	/**
		Adds a reference to a handler function that produces the data to be
		transfered.
		Use a handler function to defer creation or rendering of the data
		until it is actually accessed.

		The handler function must return the appropriate data type for the
		specified format:

		| Format | Return Type |
		| --- | --- |
		| `ClipboardFormats.TEXT_FORMAT` | `String` |
		| `ClipboardFormats.HTML_FORMAT` | `String` |
		| `ClipboardFormats.URL_FORMAT` | `String` (AIR only) |
		| `ClipboardFormats.RICH_TEXT_FORMAT` | `ByteArray` |
		| `ClipboardFormats.BITMAP_FORMAT` | `BitmapData` (AIR only) |
		| `ClipboardFormats.FILE_LIST_FORMAT` | Array of `File` (AIR only) |
		| `ClipboardFormats.FILE_PROMISE_LIST_FORMAT` | Array of `File` (AIR only) |
		| Custom format name | Non-void |

		The handler function is called when and only when the data in the
		specified format is read. Note that in some cases, the operating
		system calls the function before a drop occurs. For example, when you
		use a handler function to provide the data for a file dragged from an
		AIR application to the file system, the operating system calls the
		data handler function as soon as the drag gesture leaves the AIR
		application — typically resulting in an undesireable pause as the file
		data is downloaded or created. You can use a URLFilePromise for this
		purpose instead.

		Note that the underlying data can change between the time the handler
		is added and the time the data is read unless your application takes
		steps to protect the data. The behavior that occurs when data on the
		clipboard represented by a handler function is read more than once is
		not guaranteed. The clipboard might return the data produced by the
		first function call or it might call the function again. Do not rely
		on either behavior.

		In the application sandbox of Adobe AIR, `setDataHandler()` can be
		called anytime. In other contexts, `setDataHandler()` can only be
		called in response to a user-generated event such as a key press or
		mouse click.

		To add data directly to this Clipboard object, use the `setData()`
		method instead. If both the `setData()` and the `setDataHandler()`
		methods are called with the same format name, then the handler
		function is never called.

		_OpenFL target support:_ On the general clipboard, a handler for one of
		the standard formats is called at once, as other applications could not
		ask for its data later. As a drag begins, so are the handlers of the
		dragged Clipboard object.

		**Note:** On Mac OS, when you set the `format` parameter to
		`ClipboardFormats.URL_FORMAT`, the URL is transferred only if the
		handler function returns a valid URL. Otherwise, the Clipboard object
		is emptied (and calling `getData()` returns `null`).

		@param format       A function that returns the data to be
							transferred.
		@param handler      The format of the data.
		@param serializable Specify `true` if the object returned by `handler`
							can be serialized (and deserialized).
		@return `true` if the handler was succesfully set; `false` otherwise,
				and where Flash throws an error, for a `format` or a `handler`
				that is `null`.
		@throws IllegalOperationError The Clipboard object requested is no
									  longer in scope (AIR only).
		@throws SecurityError         Reading from or writing to the clipboard
									  is not permitted in this context. In
									  Flash Player, you can only call this
									  method successfully during the
									  processing of a user event (such as a
									  key press or mouse click). In AIR, this
									  restriction only applies to content
									  outside of the application security
									  sandbox.
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	public function setDataHandler(format:ClipboardFormats, handler:Void->Dynamic, serializable:Bool = true):Bool
	{
		if (format == null || handler == null || !ClipboardItem.isSupported(format)) return false;

		__setItem(new ClipboardItem(format, serializable, handler));
		return true;
	}

	#if (lime >= "8.4.0")
	// The data of a drag over a window. Lime lends it for one event, so what is read later is read now, but for a
	// picture, which can be large
	@:noCompletion private static function __fromDragData(data:DragData):Clipboard
	{
		var clipboard = new Clipboard();
		clipboard.__items = ClipboardItem.fromSource(data.hasFormat, data.getData);

		for (item in clipboard.__items)
		{
			if (item.format != BITMAP_FORMAT) item.read();
		}

		return clipboard;
	}

	// Without anything that other applications know, it is null
	@:noCompletion private function __toDragData():DragData
	{
		var result = new DragData();
		var hasData = false;

		for (item in __items)
		{
			if (!ClipboardItem.isStandard(item.format)) continue;

			if (result.setData(ClipboardItem.getSystemFormat(item.format), item.getSystemData())) hasData = true;
		}

		return hasData ? result : null;
	}
	#end

	@:noCompletion private function __copy():Clipboard
	{
		var clipboard = new Clipboard();
		clipboard.__items = __items.copy();
		return clipboard;
	}

	@:noCompletion private function __getItem(format:ClipboardFormats):ClipboardItem
	{
		for (item in __items)
		{
			if (item.format == format) return item;
		}

		return null;
	}

	@:noCompletion private function __setItem(item:ClipboardItem):Void
	{
		__update();

		var replaced = __getItem(item.format);

		#if lime
		if (__systemClipboard && !__owned)
		{
			// Data of this application replaces another's, rather than joining it
			__items = [];
			replaced = null;

			#if (lime >= "8.4.0")
			@:privateAccess LimeClipboard.__items = new Map();
			#end
		}
		#end

		if (replaced != null)
		{
			__items[__items.indexOf(replaced)] = item;
		}
		else
		{
			__items.push(item);
		}

		#if lime
		if (__systemClipboard) __write(item);
		#end
	}

	// Reads what the general clipboard holds, unless it is still what this application put there
	@:noCompletion private function __update():Void
	{
		#if lime
		if (!__systemClipboard) return;

		#if !(js && html5)
		if (__owned && __written != __identify()) __owned = false;
		#end

		if (!__owned) __items = ClipboardItem.fromSystem();
		#end
	}

	#if lime
	@:noCompletion private function __write(item:ClipboardItem):Void
	{
		#if (js && html5)
		// Lime writes text through the application's window
		if (Application.current == null) return __own();
		#end

		if (item.format == TEXT_FORMAT && !__sharesFormat(item))
		{
			// The browser takes text alone where it takes nothing else, as on a page without HTTPS
			LimeClipboard.text = item.getText();
		}
		#if (lime >= "8.4.0")
		else if (ClipboardItem.isStandard(item.format))
		{
			LimeClipboard.setData(ClipboardItem.getSystemFormat(item.format), item.getSystemData());
		}
		#end

		__own();
	}

	@:noCompletion private function __sharesFormat(item:ClipboardItem):Bool
	{
		#if (lime >= "8.4.0")
		for (other in __items)
		{
			if (other != item && ClipboardItem.isStandard(other.format)) return true;
		}
		#end

		return false;
	}

	@:noCompletion private function __own():Void
	{
		// Lime may have dispatched its update event for what was written
		__owned = true;
		#if !(js && html5)
		__written = __identify();
		#end
	}

	#if (js && html5)
	// A browser tells what the clipboard holds as something is pasted, and Lime dispatches its update event then
	@:noCompletion private function __onUpdate():Void
	{
		__owned = false;
	}
	#else
	@:noCompletion private static function __identify():String
	{
		// Windows ends lines its own way once it has the text
		var text = LimeClipboard.text;
		var result = text == null ? "" : text.split("\r").join("");

		#if (lime >= "8.4.0")
		for (format in [LimeClipboardFormat.HTML, LimeClipboardFormat.RICH_TEXT, LimeClipboardFormat.URL, LimeClipboardFormat.IMAGE])
		{
			result = (LimeClipboard.hasFormat(format) ? "1" : "0") + result;
		}

		var files:Array<String> = LimeClipboard.getData(LimeClipboardFormat.FILE_LIST);
		if (files != null) result = files.join("\n") + result;
		#end

		return result;
	}
	#end
	#end

	// Get & Set Methods
	@:noCompletion private function get_formats():Array<ClipboardFormats>
	{
		__update();
		return [for (item in __items) item.format];
	}

	@:noCompletion private static function get_generalClipboard():Clipboard
	{
		if (__generalClipboard == null)
		{
			__generalClipboard = new Clipboard();
			__generalClipboard.__systemClipboard = true;

			#if (lime && js && html5)
			LimeClipboard.onUpdate.add(__generalClipboard.__onUpdate);
			#end
		}

		return __generalClipboard;
	}

	@:noCompletion private function get_supportsFilePromise():Bool
	{
		return false;
	}
}

/**
	The data a Clipboard object holds in one format.
**/
@:access(openfl.utils._internal.AMFReader)
@:access(openfl.utils._internal.AMFWriter)
@:noCompletion private class ClipboardItem
{
	public var format(default, null):ClipboardFormats;

	private var clone:Dynamic;
	private var data:Dynamic;
	private var handler:Void->Dynamic;
	private var serializable:Bool;

	public function new(format:ClipboardFormats, serializable:Bool, handler:Void->Dynamic = null)
	{
		this.format = format;
		this.serializable = serializable;
		this.handler = handler;
	}

	public static function isStandard(format:ClipboardFormats):Bool
	{
		return switch (format)
		{
			case BITMAP_FORMAT, FILE_LIST_FORMAT, HTML_FORMAT, RICH_TEXT_FORMAT, TEXT_FORMAT, URL_FORMAT: true;
			default: false;
		}
	}

	public static function isSupported(format:ClipboardFormats):Bool
	{
		#if !(lime && sys && (!flash_doc_gen || air_doc_gen))
		if (format == FILE_LIST_FORMAT) return false;
		#end

		return isStandard(format) || !(StringTools.startsWith(format, "air:") || StringTools.startsWith(format, "flash:"));
	}

	// Whether `value` can be data in the format. Flash throws an error where it can't be, and for rich text in a
	// String, which can be here.
	public static function accepts(format:ClipboardFormats, value:Dynamic):Bool
	{
		return switch (format)
		{
			case BITMAP_FORMAT: isOfType(value, BitmapData) && @:privateAccess (value : BitmapData).__isValid;
			#if (lime && sys && (!flash_doc_gen || air_doc_gen))
			case FILE_LIST_FORMAT: isOfType(value, Array) && !Lambda.exists((value : Array<Dynamic>), function(file) return !isOfType(file, File));
			#end
			default: true;
		}
	}

	// Calls the handler as the data is first read, and only then
	public function read():Void
	{
		if (handler == null) return;

		var handler = this.handler;
		this.handler = null;

		try
		{
			var value = handler();
			if (value != null && accepts(format, value)) setData(value);
		}
		catch (error:Dynamic)
		{
			// As in AIR, a handler that fails gives no data
		}
	}

	// Returns false for data that leaves the clipboard as it was
	public function setData(value:Dynamic):Bool
	{
		switch (format)
		{
			case HTML_FORMAT, TEXT_FORMAT, URL_FORMAT:
				var text = Std.string(value);
				data = text == "" ? null : text;

			case RICH_TEXT_FORMAT:
				data = copyRichText(value);
				if (!isOfType(data, ByteArrayData)) data = Std.string(data);

			case BITMAP_FORMAT:
				data = copyBitmap(value);

			#if (lime && sys && (!flash_doc_gen || air_doc_gen))
			case FILE_LIST_FORMAT:
				var files:Array<File> = value;
				if (files.length == 0) return false;
				data = copyFiles(files);
			#end

			default:
				data = value;
				clone = serializable ? cloneObject(value, [], []) : null;
		}

		return true;
	}

	public function getData(transferMode:ClipboardTransferMode):Dynamic
	{
		read();
		if (data == null) return null;

		// in HashLink, a switch takes null for the first mode
		if (transferMode == null) transferMode = ORIGINAL_PREFERRED;

		return switch (format)
		{
			case HTML_FORMAT, TEXT_FORMAT, URL_FORMAT: data;
			case RICH_TEXT_FORMAT: copyRichText(data);
			case BITMAP_FORMAT: copyBitmap(data);
			#if (lime && sys && (!flash_doc_gen || air_doc_gen))
			case FILE_LIST_FORMAT: copyFiles(data);
			#end
			default:
				switch (transferMode)
				{
					case CLONE_ONLY: cloneObject(clone, [], []);
					case CLONE_PREFERRED: clone != null ? cloneObject(clone, [], []) : data;
					default: data;
				}
		}
	}

	private static inline function isOfType(value:Dynamic, type:Dynamic):Bool
	{
		return #if (haxe_ver >= 4.2) Std.isOfType(value, type) #else Std.is(value, type) #end;
	}

	private static function copyRichText(value:Dynamic):Dynamic
	{
		if (isOfType(value, ByteArrayData)) return copyBytes(value);
		return value;
	}

	private static function copyBytes(bytes:ByteArray):ByteArray
	{
		var copy = new ByteArray();
		copy.writeBytes(bytes);
		copy.position = 0;
		return copy;
	}

	// As AIR's, a picture has no transparency once it has been on a clipboard
	private static function copyBitmap(bitmapData:BitmapData):BitmapData
	{
		var copy = new BitmapData(bitmapData.width, bitmapData.height, false, 0);
		// Without mergeAlpha, Lime before 8.4 copies the pixels as they are and does not put them over black
		copy.copyPixels(bitmapData, bitmapData.rect, new Point(), null, null, true);
		return copy;
	}

	#if (lime && sys && (!flash_doc_gen || air_doc_gen))
	private static function copyFiles(files:Array<File>):Array<File>
	{
		return [for (file in files) new File(file.nativePath)];
	}
	#end

	// The copy AIR makes by writing the object as AMF and reading it again: functions are lost, and an object that
	// refers to itself does so in the copy too. Null for what holds an object of a class of the program, as that would
	// lose its class
	private static function cloneObject(value:Dynamic, originals:Array<Dynamic>, copies:Array<Dynamic>):Dynamic
	{
		switch (Type.typeof(value))
		{
			case TNull, TBool, TInt, TFloat:
				return value;

			case TObject:
				var index = originals.indexOf(value);
				if (index > -1) return copies[index];

				var copy:Dynamic = {};
				originals.push(value);
				copies.push(copy);

				for (field in Reflect.fields(value))
				{
					var member:Dynamic = Reflect.field(value, field);
					if (Reflect.isFunction(member)) continue;

					var memberCopy:Dynamic = cloneObject(member, originals, copies);
					if (memberCopy == null && member != null) return null;
					Reflect.setField(copy, field, memberCopy);
				}

				return copy;

			case TClass(type):
				if (type == cast String) return value;
				if (type == cast Date) return Date.fromTime((value : Date).getTime());
				if (isOfType(value, ByteArrayData)) return copyBytes(value);
				if (AMFWriter.__isNamed(type, "openfl.xml._internal.E4XNode"))
				{
					return AMFReader.__toXML(Reflect.callMethod(value, Reflect.field(value, "toXMLString"), []));
				}
				if (AMFWriter.__isVector(value, type)) return cloneVector(value, originals, copies);
				if (type != cast Array) return null;

				var index = originals.indexOf(value);
				if (index > -1) return copies[index];

				var array:Array<Dynamic> = value;
				var copy:Array<Dynamic> = [];
				originals.push(value);
				copies.push(copy);

				for (member in array)
				{
					var memberCopy:Dynamic = cloneObject(member, originals, copies);
					if (memberCopy == null && member != null && !Reflect.isFunction(member)) return null;
					copy.push(memberCopy);
				}

				return copy;

			default:
				return null;
		}
	}

	private static function cloneVector(value:Dynamic, originals:Array<Dynamic>, copies:Array<Dynamic>):Dynamic
	{
		var index = originals.indexOf(value);
		if (index > -1) return copies[index];
		var plain = copyPlainVector(value);
		if (plain != null)
		{
			originals.push(value);
			copies.push(plain);
			return plain;
		}
		var vector:Vector<Dynamic> = cast value;
		var copy = vector.concat();
		originals.push(value);
		copies.push(copy);
		for (i in 0...vector.length)
		{
			// Where a Vector is an Array, one of numbers or of Bools comes here too, and takes nothing else
			var member:Dynamic = vector[i];
			if (member == null || Type.getClass(member) == null && !Reflect.isObject(member)) continue;
			var memberCopy:Dynamic = cloneObject(member, originals, copies);
			if (memberCopy == null && !Reflect.isFunction(member)) return null;
			copy[i] = memberCopy;
		}
		copy.fixed = vector.fixed;
		return copy;
	}

	// Null for a Vector of objects. The others are classes of their own, and in C++ and HashLink none of them can be taken
	// for a Vector of objects
	private static function copyPlainVector(value:Dynamic):Dynamic
	{
		switch (Type.getClassName(Type.getClass(value)))
		{
			case "openfl._Vector.IntVector":
				var vector:Vector<Int> = cast value;
				var copy = vector.concat();
				copy.fixed = vector.fixed;
				return copy;

			case "openfl._Vector.FloatVector":
				var vector:Vector<Float> = cast value;
				var copy = vector.concat();
				copy.fixed = vector.fixed;
				return copy;

			case "openfl._Vector.BoolVector":
				var vector:Vector<Bool> = cast value;
				var copy = vector.concat();
				copy.fixed = vector.fixed;
				return copy;

			case "openfl._Vector.FunctionVector":
				var vector:Vector<Function> = cast value;
				var copy = vector.concat();
				copy.fixed = vector.fixed;
				return copy;

			default:
				return null;
		}
	}

	#if lime
	public function getText():String
	{
		read();
		return data == null ? "" : data;
	}

	public static function fromSystem():Array<ClipboardItem>
	{
		#if (lime >= "8.4.0")
		return fromSource(LimeClipboard.hasFormat, LimeClipboard.getData);
		#else
		var items = [];

		if (LimeClipboard.text != null)
		{
			items.push(new ClipboardItem(TEXT_FORMAT, true, function() return LimeClipboard.text));
		}

		return items;
		#end
	}
	#end

	#if (lime >= "8.4.0")
	public static function fromSource(hasFormat:LimeClipboardFormat->Bool, getData:LimeClipboardFormat->Dynamic):Array<ClipboardItem>
	{
		var items = [];
		var formats:Array<ClipboardFormats> = [HTML_FORMAT, RICH_TEXT_FORMAT, TEXT_FORMAT, URL_FORMAT, FILE_LIST_FORMAT, BITMAP_FORMAT];

		for (format in formats)
		{
			if (!isSupported(format) || !hasFormat(getSystemFormat(format))) continue;
			items.push(new ClipboardItem(format, true, function() return fromSystemData(format, getData(getSystemFormat(format)))));
		}

		return items;
	}

	public static function fromSystemFormat(format:ClipboardFormats):ClipboardItem
	{
		return new ClipboardItem(format, true, function() return fromSystemData(format, LimeClipboard.getData(getSystemFormat(format))));
	}

	private static function fromSystemData(format:ClipboardFormats, data:Dynamic):Dynamic
	{
		if (data == null) return null;

		switch (format)
		{
			case RICH_TEXT_FORMAT:
				var bytes = new ByteArray();
				bytes.writeUTFBytes(data);
				return bytes;

			case BITMAP_FORMAT:
				return BitmapData.fromImage((data : Image));

			#if (lime && sys && (!flash_doc_gen || air_doc_gen))
			case FILE_LIST_FORMAT:
				var paths:Array<String> = data;
				return [for (path in paths) new File(path)];
			#end

			default:
				return data;
		}
	}

	public static function getSystemFormat(format:ClipboardFormats):LimeClipboardFormat
	{
		return switch (format)
		{
			case HTML_FORMAT: LimeClipboardFormat.HTML;
			case RICH_TEXT_FORMAT: LimeClipboardFormat.RICH_TEXT;
			case URL_FORMAT: LimeClipboardFormat.URL;
			case FILE_LIST_FORMAT: LimeClipboardFormat.FILE_LIST;
			case BITMAP_FORMAT: LimeClipboardFormat.IMAGE;
			default: LimeClipboardFormat.TEXT;
		}
	}

	public function getSystemData():Dynamic
	{
		read();
		if (data == null) return null;

		return switch (format)
		{
			case RICH_TEXT_FORMAT if (isOfType(data, ByteArrayData)):
				var bytes = copyBytes(data);
				bytes.readUTFBytes(bytes.length);
			case BITMAP_FORMAT: (data : BitmapData).image;
			#if (lime && sys && (!flash_doc_gen || air_doc_gen))
			case FILE_LIST_FORMAT: [for (file in (data : Array<File>)) file.nativePath];
			#end
			default: data;
		}
	}
	#end
}
#else
typedef Clipboard = flash.desktop.Clipboard;
#end
