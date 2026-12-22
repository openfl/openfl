package;

import openfl.desktop.Clipboard;
import openfl.desktop.ClipboardFormats;
import openfl.desktop.ClipboardTransferMode;
import openfl.desktop.IFilePromise;
import openfl.display.BitmapData;
import openfl.errors.Error;
import openfl.events.ErrorEvent;
import openfl.utils.ByteArray;
import openfl.utils.IDataInput;
import utest.Assert;
import utest.Test;
#if (js && html5 && lime >= "8.4.0")
import js.Browser;
import lime._internal.backend.html5.HTML5Clipboard;
import lime.app.Application as LimeApplication;
import lime.system.Clipboard as LimeClipboard;
import lime.system.ClipboardFormat as LimeClipboardFormat;
#end
#if air
import flash.filesystem.File;
#elseif sys
import openfl.filesystem.File;
#end

/**
	What Clipboard objects hold and give back, the application's own and the
	general one alike. The expected values are those of AIR 32.
**/
class ClipboardDataTest extends Test
{
	private function newClipboard():Clipboard
	{
		// Lime's extern for AIR has no constructor
		return #if flash Type.createInstance(Clipboard, []) #else new Clipboard() #end;
	}

	private function eachClipboard(test:Clipboard->Void):Void
	{
		var own = newClipboard();
		test(own);

		var general = Clipboard.generalClipboard;
		general.clear();
		test(general);
		general.clear();
	}

	private function raises(id:Int, message:String, call:Void->Void):Void
	{
		try
		{
			call();
			Assert.fail("Nothing was thrown, instead of: " + message);
		}
		catch (error:Error)
		{
			Assert.equals(id, error.errorID);
			if (message != null) Assert.equals(message, error.message);
		}
	}

	private function bytes(text:String):ByteArray
	{
		var result = new ByteArray();
		result.writeUTFBytes(text);
		return result;
	}

	public function test_new_isEmpty()
	{
		var clipboard = newClipboard();
		Assert.equals(0, clipboard.formats.length);
		Assert.isFalse(clipboard.hasFormat(ClipboardFormats.TEXT_FORMAT));
		Assert.isNull(clipboard.getData(ClipboardFormats.TEXT_FORMAT));
		Assert.isNull(clipboard.getData("com.example.none"));
	}

	public function test_formats_areInTheOrderTheyWereFirstSet()
	{
		eachClipboard(function(clipboard)
		{
			clipboard.setData(ClipboardFormats.TEXT_FORMAT, "a");
			clipboard.setData(ClipboardFormats.HTML_FORMAT, "b");
			clipboard.setData("com.example.own", "c");
			clipboard.setData(ClipboardFormats.TEXT_FORMAT, "d");
			clipboard.setDataHandler(ClipboardFormats.HTML_FORMAT, function():Dynamic return "h");

			Assert.equals("air:text,air:html,com.example.own", clipboard.formats.join(","));
			Assert.equals("d", clipboard.getData(ClipboardFormats.TEXT_FORMAT));
			Assert.equals("h", clipboard.getData(ClipboardFormats.HTML_FORMAT));
		});
	}

	public function test_clearData_leavesTheOtherFormats()
	{
		eachClipboard(function(clipboard)
		{
			clipboard.setData(ClipboardFormats.TEXT_FORMAT, "a");
			clipboard.setData(ClipboardFormats.HTML_FORMAT, "b");
			clipboard.setData(ClipboardFormats.URL_FORMAT, "https://example.com/");
			clipboard.setData("com.example.own", 5);
			clipboard.clearData(ClipboardFormats.TEXT_FORMAT);
			clipboard.clearData("com.example.none");

			Assert.equals("air:html,air:url,com.example.own", clipboard.formats.join(","));
			Assert.isNull(clipboard.getData(ClipboardFormats.TEXT_FORMAT));
			Assert.equals("b", clipboard.getData(ClipboardFormats.HTML_FORMAT));
			Assert.equals("https://example.com/", clipboard.getData(ClipboardFormats.URL_FORMAT));
			Assert.equals(5, clipboard.getData("com.example.own"));

			clipboard.clearData("com.example.own");
			Assert.equals("air:html,air:url", clipboard.formats.join(","));
			Assert.isFalse(clipboard.hasFormat("com.example.own"));
		});
	}

	public function test_clear_removesEveryFormat()
	{
		eachClipboard(function(clipboard)
		{
			clipboard.setData(ClipboardFormats.TEXT_FORMAT, "a");
			clipboard.setData("com.example.own", 5);
			clipboard.clear();

			Assert.equals(0, clipboard.formats.length);
			Assert.isNull(clipboard.getData(ClipboardFormats.TEXT_FORMAT));
			Assert.isNull(clipboard.getData("com.example.own"));
		});
	}

	public function test_setData_textFormats()
	{
		eachClipboard(function(clipboard)
		{
			for (format in [ClipboardFormats.TEXT_FORMAT, ClipboardFormats.HTML_FORMAT, ClipboardFormats.URL_FORMAT])
			{
				Assert.isTrue(clipboard.setData(format, 5));
				Assert.isTrue(clipboard.getData(format) == "5");

				// Not checked, not even that it is a URL
				Assert.isTrue(clipboard.setData(format, "<b>x</b> \u00E9"));
				Assert.equals("<b>x</b> \u00E9", clipboard.getData(format));
			}
		});
	}

	public function test_setData_textFormats_ofNothing()
	{
		eachClipboard(function(clipboard)
		{
			Assert.isTrue(clipboard.setData(ClipboardFormats.TEXT_FORMAT, ""));
			Assert.isTrue(clipboard.hasFormat(ClipboardFormats.TEXT_FORMAT));
			Assert.isNull(clipboard.getData(ClipboardFormats.TEXT_FORMAT));
		});
	}

	public function test_setData_standardFormats_ignoreTheTransferMode()
	{
		eachClipboard(function(clipboard)
		{
			clipboard.setData(ClipboardFormats.TEXT_FORMAT, "abc", false);
			Assert.equals("abc", clipboard.getData(ClipboardFormats.TEXT_FORMAT, ClipboardTransferMode.CLONE_ONLY));
			Assert.equals("abc", clipboard.getData(ClipboardFormats.TEXT_FORMAT, ClipboardTransferMode.ORIGINAL_ONLY));
		});
	}

	public function test_setData_richText()
	{
		eachClipboard(function(clipboard)
		{
			var richText = bytes("{\\rtf1 hi}");
			Assert.isTrue(clipboard.setData(ClipboardFormats.RICH_TEXT_FORMAT, richText));
			richText.position = 0;
			richText.writeUTFBytes("changed");

			var pasted:ByteArray = clipboard.getData(ClipboardFormats.RICH_TEXT_FORMAT);
			Assert.equals(10, pasted.length);
			Assert.equals(0, pasted.position);
			Assert.equals("{\\rtf1 hi}", pasted.readUTFBytes(10));

			pasted = clipboard.getData(ClipboardFormats.RICH_TEXT_FORMAT);
			Assert.equals(0, pasted.position);

			raises(1034, null, function() clipboard.setData(ClipboardFormats.RICH_TEXT_FORMAT, "text"));
			Assert.isTrue(clipboard.hasFormat(ClipboardFormats.RICH_TEXT_FORMAT));
		});
	}

	public function test_setData_bitmap()
	{
		eachClipboard(function(clipboard)
		{
			var bitmapData = new BitmapData(3, 2, true, 0xFF00FF00);
			bitmapData.setPixel32(1, 1, 0x80FF0000);
			Assert.isTrue(clipboard.setData(ClipboardFormats.BITMAP_FORMAT, bitmapData));
			bitmapData.fillRect(bitmapData.rect, 0xFF0000FF);

			var pasted:BitmapData = clipboard.getData(ClipboardFormats.BITMAP_FORMAT);
			Assert.equals(3, pasted.width);
			Assert.equals(2, pasted.height);

			// The picture is over black where it was transparent
			Assert.isFalse(pasted.transparent);
			Assert.equals(0x00FF00, pasted.getPixel(0, 0));
			Assert.equals(0x800000, pasted.getPixel(1, 1));

			pasted.setPixel(0, 0, 0x123456);
			pasted = clipboard.getData(ClipboardFormats.BITMAP_FORMAT);
			Assert.equals(0x00FF00, pasted.getPixel(0, 0));

			raises(1034, null, function() clipboard.setData(ClipboardFormats.BITMAP_FORMAT, "text"));
			Assert.isTrue(clipboard.hasFormat(ClipboardFormats.BITMAP_FORMAT));
		});
	}

	#if (sys || air)
	public function test_setData_fileList()
	{
		eachClipboard(function(clipboard)
		{
			var folder = File.documentsDirectory;
			var file = folder.resolvePath("one.txt");
			var files = [file, folder];
			Assert.isTrue(clipboard.setData(ClipboardFormats.FILE_LIST_FORMAT, files));
			files.pop();

			var pasted:Array<File> = clipboard.getData(ClipboardFormats.FILE_LIST_FORMAT);
			Assert.equals(2, pasted.length);
			Assert.equals(file.nativePath, pasted[0].nativePath);
			Assert.equals(folder.nativePath, pasted[1].nativePath);
			Assert.isFalse(pasted[0] == file);

			pasted.pop();
			pasted = clipboard.getData(ClipboardFormats.FILE_LIST_FORMAT);
			Assert.equals(2, pasted.length);

			raises(1034, null, function() clipboard.setData(ClipboardFormats.FILE_LIST_FORMAT, "text"));
			raises(0, "Data for file list format must be an array of Files", function() clipboard.setData(ClipboardFormats.FILE_LIST_FORMAT, ["text"]));

			// An empty list is taken, and changes nothing
			var none:Array<File> = [];
			Assert.isTrue(clipboard.setData(ClipboardFormats.FILE_LIST_FORMAT, none));
			pasted = clipboard.getData(ClipboardFormats.FILE_LIST_FORMAT);
			Assert.equals(2, pasted.length);
			clipboard.clear();
			Assert.isTrue(clipboard.setData(ClipboardFormats.FILE_LIST_FORMAT, none));
			Assert.isFalse(clipboard.hasFormat(ClipboardFormats.FILE_LIST_FORMAT));
			Assert.isNull(clipboard.getData(ClipboardFormats.FILE_LIST_FORMAT));
		});
	}
	#end

	#if (js && html5)
	public function test_setData_fileListInABrowser()
	{
		// A page has no File objects
		eachClipboard(function(clipboard)
		{
			var files:Array<Dynamic> = [];
			Assert.isFalse(clipboard.setData(ClipboardFormats.FILE_LIST_FORMAT, files));
			Assert.isFalse(clipboard.setDataHandler(ClipboardFormats.FILE_LIST_FORMAT, function():Dynamic return files));
			Assert.isFalse(clipboard.hasFormat(ClipboardFormats.FILE_LIST_FORMAT));
		});
	}
	#end

	public function test_filePromises_areAnEmptyListWhereThereAreNone()
	{
		eachClipboard(function(clipboard)
		{
			var promises:Array<Dynamic> = clipboard.getData(ClipboardFormats.FILE_PROMISE_LIST_FORMAT);
			Assert.equals(0, promises.length);
			Assert.isFalse(clipboard.hasFormat(ClipboardFormats.FILE_PROMISE_LIST_FORMAT));
		});

		// As the general clipboard does in AIR
		var clipboard = Clipboard.generalClipboard;
		Assert.isFalse(clipboard.supportsFilePromise);
		Assert.isFalse(clipboard.setData(ClipboardFormats.FILE_PROMISE_LIST_FORMAT, []));
		Assert.equals(0, clipboard.formats.length);

		#if !flash
		Assert.isFalse(newClipboard().supportsFilePromise);
		#end
	}

	#if !flash
	public function test_filePromise_canBeImplemented()
	{
		var promise:IFilePromise = new FilePromise();
		Assert.isTrue(promise.isAsync);
		Assert.equals("folder/file.txt", promise.relativePath);
		Assert.isNull(promise.open());
		promise.reportError(null);
		promise.close();
		Assert.equals("reported,closed", cast(promise, FilePromise).calls.join(","));
	}
	#end

	public function test_ownFormats_giveTheOriginalAndAClone()
	{
		eachClipboard(function(clipboard)
		{
			var data:Dynamic = {number: 5, list: [1, 2]};
			Assert.isTrue(clipboard.setData("com.example.own", data));
			Assert.isTrue(clipboard.getData("com.example.own") == data);
			Assert.isTrue(clipboard.getData("com.example.own", ClipboardTransferMode.ORIGINAL_PREFERRED) == data);
			Assert.isTrue(clipboard.getData("com.example.own", ClipboardTransferMode.ORIGINAL_ONLY) == data);

			// The clone is made as the data is set
			data.number = 6;
			data.list.push(3);

			for (mode in [ClipboardTransferMode.CLONE_PREFERRED, ClipboardTransferMode.CLONE_ONLY])
			{
				var clone:Dynamic = clipboard.getData("com.example.own", mode);
				Assert.isFalse(clone == data);
				Assert.equals(5, clone.number);
				Assert.equals(2, clone.list.length);

				clone.number = 7;
				clone.list.push(8);
				clone = clipboard.getData("com.example.own", mode);
				Assert.equals(5, clone.number);
				Assert.equals(2, clone.list.length);
			}
		});
	}

	public function test_ownFormats_notSerializable_haveNoClone()
	{
		eachClipboard(function(clipboard)
		{
			var data:Dynamic = {number: 5};
			Assert.isTrue(clipboard.setData("com.example.own", data, false));
			Assert.isTrue(clipboard.getData("com.example.own") == data);
			Assert.isTrue(clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_PREFERRED) == data);
			Assert.isNull(clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_ONLY));
		});
	}

	public function test_ownFormats_clonesOfValues()
	{
		var clipboard = newClipboard();
		var clone = function(value:Dynamic):Dynamic
		{
			clipboard.setData("com.example.own", value);
			return clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_ONLY);
		}

		Assert.isTrue(clone(true) == true);
		Assert.isTrue(clone(1.5) == 1.5);
		Assert.isTrue(clone("text") == "text");
		Assert.isTrue(clone(false) == false);
		Assert.isTrue(clone(0) == 0);
		Assert.isTrue(clipboard.hasFormat("com.example.own"));

		var date = Date.fromTime(5000);
		var dateClone:Date = clone(date);
		Assert.equals(date.getTime(), dateClone.getTime());

		var bytes = bytes("abc");
		var bytesClone:ByteArray = clone(bytes);
		Assert.equals(3, bytes.position);
		Assert.equals(0, bytesClone.position);
		Assert.equals("abc", bytesClone.readUTFBytes(3));

		// Functions have no clone, and are left out of an object's
		Assert.isNull(clone(function() {}));
		var object:Dynamic = clone({number: 1, call: function() {}, nothing: null});
		Assert.equals(1, object.number);
		Assert.isNull(object.call);
		Assert.isNull(object.nothing);

		var array:Array<Dynamic> = clone([1, null, [2, {number: 3}]]);
		Assert.equals(3, array.length);
		Assert.isNull(array[1]);
		Assert.equals(3, array[2][1].number);
	}

	public function test_ownFormats_cloneOfAnObjectThatRefersToItself()
	{
		var clipboard = newClipboard();
		var data:Dynamic = {number: 1};
		data.self = data;
		var list:Array<Dynamic> = [data];
		list.push(list);
		data.list = list;
		clipboard.setData("com.example.own", data);

		var clone:Dynamic = clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_ONLY);
		Assert.equals(1, clone.number);
		Assert.isTrue(clone.self == clone);
		Assert.isTrue(clone.list[0] == clone);
		Assert.isTrue(clone.list[1] == clone.list);
		Assert.isFalse(clone == data);
	}

	#if !flash
	// AIR gives an object without a class instead, which Haxe has no way to make on every target
	public function test_ownFormats_objectsOfAClassHaveNoClone()
	{
		var clipboard = newClipboard();
		var data:Dynamic = [{clipboard: clipboard}];
		clipboard.setData("com.example.own", data);
		Assert.isTrue(clipboard.getData("com.example.own") == data);
		Assert.isTrue(clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_PREFERRED) == data);
		Assert.isNull(clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_ONLY));
		clipboard.setData("com.example.own", clipboard);
		Assert.isNull(clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_ONLY));
	}
	#end

	public function test_ownFormats_names()
	{
		eachClipboard(function(clipboard)
		{
			for (format in ["air:", "air:own", "air:TEXT", "flash:", "flash:own"])
			{
				Assert.isFalse(clipboard.setData(format, "x"));
				Assert.isFalse(clipboard.setDataHandler(format, function():Dynamic return "x"));
				Assert.isFalse(clipboard.hasFormat(format));
			}

			for (format in ["air", "AIR:own", "flashy", "Flash:own", "com.example.air:own", ""])
			{
				Assert.isTrue(clipboard.setData(format, "x"));
				Assert.isTrue(clipboard.hasFormat(format));
				Assert.equals("x", clipboard.getData(format));
			}

			Assert.equals(6, clipboard.formats.length);
		});
	}

	public function test_setDataHandler_isCalledOnceAndKept()
	{
		// On the general clipboard, OpenFL calls the handler of a standard format earlier than AIR does
		var clipboard = newClipboard();

		for (format in [ClipboardFormats.TEXT_FORMAT, "com.example.own"])
		{
			var calls = 0;
			Assert.isTrue(clipboard.setDataHandler(format, function():Dynamic return "made" + (++calls)));
			Assert.isTrue(clipboard.hasFormat(format));
			Assert.isTrue(clipboard.formats.indexOf(format) > -1);
			Assert.equals(0, calls);
			Assert.equals("made1", clipboard.getData(format));
			Assert.equals("made1", clipboard.getData(format));
			Assert.equals(1, calls);
		}
	}

	public function test_setDataHandler_replacesDataAndIsReplacedByIt()
	{
		eachClipboard(function(clipboard)
		{
			clipboard.setDataHandler(ClipboardFormats.TEXT_FORMAT, function():Dynamic return "early");
			clipboard.setData(ClipboardFormats.TEXT_FORMAT, "plain");
			Assert.equals("plain", clipboard.getData(ClipboardFormats.TEXT_FORMAT));
			clipboard.setDataHandler(ClipboardFormats.TEXT_FORMAT, function():Dynamic return "late");
			Assert.equals("late", clipboard.getData(ClipboardFormats.TEXT_FORMAT));
		});
	}

	public function test_setDataHandler_ofAnOwnFormat()
	{
		eachClipboard(function(clipboard)
		{
			var calls = 0;
			var handler = function():Dynamic return {number: ++calls};
			clipboard.setDataHandler("com.example.own", handler);

			var clone:Dynamic = clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_ONLY);
			var original:Dynamic = clipboard.getData("com.example.own");
			Assert.equals(1, clone.number);
			Assert.equals(1, original.number);
			Assert.isFalse(clone == original);
			Assert.isTrue(clipboard.getData("com.example.own") == original);
			Assert.equals(1, calls);

			// AIR would go on giving the clone from before, if it were not cleared
			clipboard.clear();
			clipboard.setDataHandler("com.example.own", handler, false);
			Assert.isNull(clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_ONLY));
			original = clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_PREFERRED);
			Assert.equals(2, original.number);
			Assert.equals(2, calls);
		});
	}

	public function test_setDataHandler_thatGivesNoData()
	{
		eachClipboard(function(clipboard)
		{
			var handlers:Array<Void->Dynamic> = [
				function():Dynamic return null,
				function():Dynamic return throw "failed",
				function():Dynamic return "wrong"
			];

			for (handler in handlers)
			{
				clipboard.clear();
				Assert.isTrue(clipboard.setDataHandler(ClipboardFormats.BITMAP_FORMAT, handler));
				Assert.isNull(clipboard.getData(ClipboardFormats.BITMAP_FORMAT));
				Assert.isTrue(clipboard.hasFormat(ClipboardFormats.BITMAP_FORMAT));
				Assert.equals(1, clipboard.formats.length);
			}

			clipboard.setDataHandler(ClipboardFormats.TEXT_FORMAT, function():Dynamic return 5);
			Assert.isTrue(clipboard.getData(ClipboardFormats.TEXT_FORMAT) == "5");
		});
	}

	#if (js && html5 && lime >= "8.4.0")
	@:access(lime._internal.backend.html5.HTML5Clipboard)
	@:access(lime.app.Application)
	@:access(lime.system.Clipboard)
	public function test_generalClipboard_afterAPasteInABrowser()
	{
		// Without this class, Lime keeps to itself what it would give the browser: the user's clipboard is left alone
		var window:Dynamic = Browser.window;
		var itemClass = window.ClipboardItem;
		window.ClipboardItem = null;
		var application = LimeApplication.current;
		LimeApplication.current = new LimeApplication();

		var clipboard = Clipboard.generalClipboard;
		clipboard.clear();
		clipboard.setData("own", 5);
		clipboard.setData(TEXT_FORMAT, "mine");
		// Lime dispatched its event as the text was set, but nobody else changed the clipboard
		Assert.same(["own", TEXT_FORMAT], clipboard.formats);
		Assert.equals("mine", LimeClipboard.text);

		// This is what Lime does once the user pastes something in the page
		HTML5Clipboard.data = [LimeClipboardFormat.HTML => "<b>theirs</b>"];
		LimeClipboard.onUpdate.dispatch();
		Assert.same([HTML_FORMAT], clipboard.formats);
		Assert.equals("<b>theirs</b>", clipboard.getData(HTML_FORMAT));
		Assert.isNull(clipboard.getData("own"));

		clipboard.setData("own", 6);
		clipboard.setData(TEXT_FORMAT, "mine again");
		Assert.equals(1, Lambda.count(LimeClipboard.__items));
		clipboard.clear();
		Assert.equals(0, clipboard.formats.length);
		// Lime would write this again with the next item
		Assert.equals(0, Lambda.count(LimeClipboard.__items));
		clipboard.setData("own", 7);
		Assert.same(["own"], clipboard.formats);
		clipboard.clear();

		HTML5Clipboard.data = new Map();
		LimeApplication.current = application;
		window.ClipboardItem = itemClass;
	}
	#end

	public function test_nullParameters()
	{
		eachClipboard(function(clipboard)
		{
			raises(2007, "Error #2007: Parameter format must be non-null.", function() clipboard.setData(null, "a"));
			raises(2007, "Error #2007: Parameter data must be non-null.", function() clipboard.setData(ClipboardFormats.TEXT_FORMAT, null));
			raises(2007, "Error #2007: Parameter format must be non-null.", function() clipboard.clearData(null));
			raises(2007, "Error #2007: Parameter format must be non-null.",
				function() clipboard.setDataHandler(null, function():Dynamic return "a"));
			raises(2007, "Error #2007: Parameter handler must be non-null.",
				function() clipboard.setDataHandler(ClipboardFormats.TEXT_FORMAT, null));
			raises(1009, "Error #1009: Cannot access a property or method of a null object reference.", function() clipboard.getData(null));
			Assert.isFalse(clipboard.hasFormat(null));
		});
	}
}

#if !flash
private class FilePromise implements IFilePromise
{
	public var calls:Array<String> = [];

	public var isAsync(get, never):Bool;
	public var relativePath(get, never):String;

	public function new() {}

	public function close():Void
	{
		calls.push("closed");
	}

	public function open():IDataInput
	{
		return null;
	}

	public function reportError(e:ErrorEvent):Void
	{
		calls.push("reported");
	}

	private function get_isAsync():Bool
	{
		return true;
	}

	private function get_relativePath():String
	{
		return "folder/file.txt";
	}
}
#end
