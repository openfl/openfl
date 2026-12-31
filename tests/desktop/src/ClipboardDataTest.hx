package;

import openfl.Vector;
import openfl.desktop.Clipboard;
import openfl.desktop.ClipboardFormats;
import openfl.desktop.ClipboardTransferMode;
import openfl.desktop.IFilePromise;
import openfl.display.BitmapData;
import openfl.errors.Error;
import openfl.events.ErrorEvent;
import openfl.utils.ByteArray;
import openfl.utils.IDataInput;
import openfl.xml.XML;
import utest.Assert;
import utest.Test;
#if (js && html5 && lime >= "8.4.0")
import js.Browser;
import lime._internal.backend.html5.HTML5Clipboard;
import lime.app.Application as LimeApplication;
import lime.system.Clipboard as LimeClipboard;
import lime.system.ClipboardFormat as LimeClipboardFormat;
#end
#if (!flash && (lime >= "8.4.0") && !(js && html5))
import lime.graphics.Image;
import lime.system.Clipboard as LimeClipboard;
import lime.system.ClipboardFormat as LimeClipboardFormat;
#end
#if (!flash && lime && (lime < "8.4.0") && !(js && html5))
import lime.system.Clipboard as LimeClipboard;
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
			// Haxe 3 would make haxe.io.Bytes of it
			var data = #if (flash && !haxe4) (richText : ByteArrayData) #else richText #end;
			Assert.isTrue(clipboard.setData(ClipboardFormats.RICH_TEXT_FORMAT, data));
			richText.position = 0;
			richText.writeUTFBytes("changed");

			var pasted:ByteArray = cast clipboard.getData(ClipboardFormats.RICH_TEXT_FORMAT);
			Assert.equals(10, pasted.length);
			Assert.equals(0, pasted.position);
			Assert.equals("{\\rtf1 hi}", pasted.readUTFBytes(10));

			pasted = cast clipboard.getData(ClipboardFormats.RICH_TEXT_FORMAT);
			Assert.equals(0, pasted.position);

			#if flash
			raises(1034, null, function() clipboard.setData(ClipboardFormats.RICH_TEXT_FORMAT, "text"));
			#end
			Assert.isTrue(clipboard.hasFormat(ClipboardFormats.RICH_TEXT_FORMAT));
		});
	}

	#if !flash
	public function test_setData_richTextInAString()
	{
		// Flash refuses a String. OpenFL takes one, as it always has
		eachClipboard(function(clipboard)
		{
			Assert.isTrue(clipboard.setData(ClipboardFormats.RICH_TEXT_FORMAT, "{\\rtf1 hi}"));
			Assert.equals("{\\rtf1 hi}", Std.string(clipboard.getData(ClipboardFormats.RICH_TEXT_FORMAT)));
			Assert.isTrue(clipboard.setDataHandler(ClipboardFormats.RICH_TEXT_FORMAT, function():Dynamic return "{\\rtf1 ho}"));
			Assert.equals("{\\rtf1 ho}", Std.string(clipboard.getData(ClipboardFormats.RICH_TEXT_FORMAT)));
		});
	}
	#end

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

			#if flash
			raises(1034, null, function() clipboard.setData(ClipboardFormats.BITMAP_FORMAT, "text"));
			#else
			// OpenFL throws no error, as it never has, and keeps the picture
			var disposed = new BitmapData(1, 1);
			disposed.dispose();

			for (wrong in (["text", disposed] : Array<Dynamic>))
			{
				Assert.isFalse(clipboard.setData(ClipboardFormats.BITMAP_FORMAT, wrong));
			}

			pasted = clipboard.getData(ClipboardFormats.BITMAP_FORMAT);
			Assert.equals(3, pasted.width);
			#end
			Assert.isTrue(clipboard.hasFormat(ClipboardFormats.BITMAP_FORMAT));

			#if !flash
			// A handler that gives something else gives no picture
			clipboard.clear();
			clipboard.setDataHandler(ClipboardFormats.BITMAP_FORMAT, function():Dynamic return "text");
			Assert.isNull(clipboard.getData(ClipboardFormats.BITMAP_FORMAT));
			#end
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

			#if flash
			raises(1034, null, function() clipboard.setData(ClipboardFormats.FILE_LIST_FORMAT, "text"));
			raises(0, "Data for file list format must be an array of Files", function() clipboard.setData(ClipboardFormats.FILE_LIST_FORMAT, ["text"]));
			#else
			// OpenFL throws no error, as it never has
			for (wrong in (["text", ["text"], [file, null], {length: 1}] : Array<Dynamic>))
			{
				Assert.isFalse(clipboard.setData(ClipboardFormats.FILE_LIST_FORMAT, wrong));
			}
			#end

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
		var bytesClone:ByteArray = cast clone(bytes);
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

	public function test_ownFormats_clonesOfVectorsAndXML()
	{
		var clipboard = newClipboard();
		var numbers = new Vector<Int>(2, true);
		numbers[0] = 5;
		var texts = Vector.ofArray(["a", "b"]);
		var object = {number: 1};
		// Haxe 3 has no ofArray() for objects without a class
		var objects = new Vector<{number:Int}>();
		objects.push(object);
		var data:Dynamic = {numbers: numbers, texts: texts, objects: objects, xml: new XML("<a b='1'><c/></a>")};
		Assert.isTrue(clipboard.setData("com.example.own", data));
		numbers[0] = 6;
		texts.push("c");
		object.number = 2;

		for (mode in [ClipboardTransferMode.CLONE_PREFERRED, ClipboardTransferMode.CLONE_ONLY])
		{
			var clone:Dynamic = clipboard.getData("com.example.own", mode);
			Assert.isFalse(clone == data);
			var numbers:Vector<Int> = clone.numbers;
			Assert.equals(2, numbers.length);
			Assert.equals(5, numbers[0]);
			Assert.isTrue(numbers.fixed);
			// AIR makes it a Vector of objects
			var texts:Vector<Dynamic> = clone.texts;
			Assert.equals("a,b", texts.join(","));
			var objects:Vector<Dynamic> = clone.objects;
			Assert.equals(1, objects[0].number);
			var xml:XML = clone.xml;
			Assert.equals("1", Std.string(xml.attribute("b")));
			Assert.equals(1, xml.children().length());
		}
	}

	public function test_ownFormats_clonesOfVectorsOfEachKind()
	{
		var clipboard = newClipboard();
		var numbers = Vector.ofArray([0.5, 2]);
		var data:Dynamic = {numbers: numbers, again: numbers};
		clipboard.setData("com.example.own", data);
		numbers[0] = 7;
		var clone:Dynamic = clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_ONLY);
		var copy:Vector<Float> = clone.numbers;
		Assert.equals("0.5,2", copy.join(","));
		Assert.isFalse(copy.fixed);
		Assert.isTrue(clone.again == clone.numbers);

		#if !flash
		// AIR makes it a Vector of objects
		var flags = Vector.ofArray([true, false]);
		clipboard.setData("com.example.own", flags);
		flags[0] = false;
		var flagsCopy:Vector<Bool> = clipboard.getData("com.example.own", ClipboardTransferMode.CLONE_ONLY);
		Assert.isTrue(flagsCopy[0]);
		Assert.isFalse(flagsCopy[1]);
		Assert.equals(2, flagsCopy.length);
		#end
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
			clipboard.clear();
			clipboard.setDataHandler(ClipboardFormats.TEXT_FORMAT, function():Dynamic return null);
			Assert.isNull(clipboard.getData(ClipboardFormats.TEXT_FORMAT));
		});
	}

	#if (!flash && (lime >= "8.4.0") && !(js && html5))
	// Puts data on the system's clipboard as another application would, and is false where there is no such clipboard, as
	// in a program without a window
	private function putThere(items:Array<{format:LimeClipboardFormat, data:Dynamic}>):Bool
	{
		#if sys
		if (Sys.getEnv("SDL_VIDEODRIVER") == "dummy")
		{
			// SDL's driver without a display has a text of its own, which no other application sees
			Assert.pass("Skipping the system's clipboard");
			return false;
		}
		#end

		LimeClipboard.clear();
		for (item in items) LimeClipboard.setData(item.format, item.data);
		@:privateAccess LimeClipboard.__items = new Map();
		for (item in items)
		{
			if (LimeClipboard.hasFormat(item.format)) continue;
			Assert.pass("Skipping the system's clipboard");
			return false;
		}
		return true;
	}

	private function image(width:Int):Image
	{
		return new BitmapData(width, 2, false, 0x123456).image;
	}

	public function test_generalClipboard_replacesWhatIsThere()
	{
		if (!putThere([{format: HTML, data: "<b>theirs</b>"}, {format: TEXT, data: "theirs"}])) return;

		var general = Clipboard.generalClipboard;
		Assert.same([HTML_FORMAT, TEXT_FORMAT], general.formats);
		Assert.equals("<b>theirs</b>", general.getData(HTML_FORMAT));
		general.setData(TEXT_FORMAT, "mine");
		Assert.same([TEXT_FORMAT], general.formats);
		Assert.isFalse(LimeClipboard.hasFormat(HTML));
		Assert.equals("mine", LimeClipboard.text);

		// What this application puts there next joins it, in any order
		general.setData(HTML_FORMAT, "<i>mine</i>");
		Assert.equals("mine", LimeClipboard.text);
		Assert.equals("<i>mine</i>", LimeClipboard.getData(HTML));
		general.setData(TEXT_FORMAT, "changed");
		Assert.equals("changed", LimeClipboard.text);
		Assert.equals("<i>mine</i>", LimeClipboard.getData(HTML));

		// Formats of its own stay in this application, and go with the rest
		general.clear();
		general.setData("com.example.own", 5);
		Assert.isFalse(LimeClipboard.hasFormat(TEXT) && LimeClipboard.text != "");
		general.setData(TEXT_FORMAT, "");
		Assert.equals("", LimeClipboard.text);
		general.setData(TEXT_FORMAT, "a\nb");
		Assert.same(["com.example.own", TEXT_FORMAT], general.formats);
		general.clear();
	}

	public function test_generalClipboard_clearDataLeavesTheRestThere()
	{
		var theirs:Array<{format:LimeClipboardFormat, data:Dynamic}> = [{format: HTML, data: "<b>theirs</b>"}, {format: TEXT, data: "theirs"}];
		if (!putThere(theirs)) return;

		var general = Clipboard.generalClipboard;
		general.clearData(TEXT_FORMAT);
		Assert.isFalse(LimeClipboard.hasFormat(TEXT) && LimeClipboard.text != "");
		Assert.equals("<b>theirs</b>", LimeClipboard.getData(HTML));
		Assert.same([HTML_FORMAT], general.formats);

		// Without such data it stays the other application's
		putThere(theirs);
		general.clearData(URL_FORMAT);
		Assert.isFalse(@:privateAccess general.__owned);
		Assert.same([HTML_FORMAT, TEXT_FORMAT], general.formats);

		// A clipboard of this application is another matter
		var own = newClipboard();
		own.setData(TEXT_FORMAT, "own");
		own.setData(HTML_FORMAT, "<i>own</i>");
		own.clearData(TEXT_FORMAT);
		own.clear();
		Assert.equals("theirs", LimeClipboard.text);
		Assert.equals("<b>theirs</b>", LimeClipboard.getData(HTML));
		general.clear();
	}

	public function test_generalClipboard_noticesWhatOthersPutThere()
	{
		var general = Clipboard.generalClipboard;
		general.clear();
		general.setData("com.example.own", 5);
		general.setData(TEXT_FORMAT, "mine");
		if (!putThere([{format: TEXT, data: "theirs"}])) return;
		Assert.same([TEXT_FORMAT], general.formats);
		Assert.equals("theirs", general.getData(TEXT_FORMAT));

		general.setData(TEXT_FORMAT, "same");
		putThere([{format: TEXT, data: "same"}, {format: HTML, data: "<b>theirs</b>"}]);
		Assert.same([HTML_FORMAT, TEXT_FORMAT], general.formats);

		#if sys
		var folder = File.documentsDirectory;
		general.clear();
		general.setData(FILE_LIST_FORMAT, [folder]);
		putThere([{format: FILE_LIST, data: [folder.resolvePath("theirs.txt").nativePath]}]);
		var files:Array<File> = general.getData(FILE_LIST_FORMAT);
		Assert.same(["theirs.txt"], [for (file in files) file.name]);
		#end

		// Two pictures look the same from outside
		general.clear();
		general.setData(BITMAP_FORMAT, new BitmapData(5, 2));
		putThere([{format: IMAGE, data: image(4)}, {format: TEXT, data: "theirs"}]);
		general.setData(BITMAP_FORMAT, new BitmapData(5, 2));
		putThere([{format: IMAGE, data: image(3)}]);
		var picture:BitmapData = general.getData(BITMAP_FORMAT);
		Assert.equals(3, picture.width);

		putThere([{format: IMAGE, data: image(3)}, {format: TEXT, data: "theirs"}]);
		var own = newClipboard();
		own.setData(BITMAP_FORMAT, new BitmapData(5, 2));
		own.setData(TEXT_FORMAT, "own");
		picture = own.getData(BITMAP_FORMAT);
		Assert.equals(5, picture.width);
		Assert.equals("own", own.getData(TEXT_FORMAT));
		general.clear();
	}
	#end

	#if (!flash && lime && (lime < "8.4.0") && !(js && html5))
	public function test_generalClipboard_noticesTheTextOfOthers()
	{
		var general = Clipboard.generalClipboard;
		general.setData("com.example.own", 5);
		LimeClipboard.text = "theirs";

		if (LimeClipboard.text != "theirs")
		{
			Assert.pass("Skipping the system's clipboard, which needs a window");
			return;
		}

		Assert.same([TEXT_FORMAT], general.formats);
		Assert.equals("theirs", general.getData(TEXT_FORMAT));
		general.clear();
		Assert.same([], general.formats);

		// They can empty it too
		general.setData(TEXT_FORMAT, "mine");
		Assert.equals("mine", LimeClipboard.text);
		LimeClipboard.text = null;
		Assert.isNull(LimeClipboard.text);
		Assert.same([], general.formats);

		// What is set next takes the place of what they put there
		LimeClipboard.text = "theirs";
		general.setData(HTML_FORMAT, "<b>mine</b>");
		Assert.same([HTML_FORMAT], general.formats);
		general.clear();
	}
	#end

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

		// What was pasted before the application first asked is there as well
		@:privateAccess Clipboard.__generalClipboard = null;
		HTML5Clipboard.data = [LimeClipboardFormat.HTML => "<b>before</b>"];
		var clipboard = Clipboard.generalClipboard;
		Assert.same([HTML_FORMAT], clipboard.formats);
		clipboard.clear();
		clipboard.setData("own", 5);
		clipboard.setData(TEXT_FORMAT, "mine");
		// Lime dispatched its event as the text was set, but nobody else changed the clipboard
		Assert.same(["own", TEXT_FORMAT], clipboard.formats);
		Assert.equals("mine", LimeClipboard.text);

		// This is what Lime does once the user pastes something in the page
		// A page has no File objects, so files that are pasted do not count
		HTML5Clipboard.data = [LimeClipboardFormat.HTML => "<b>theirs</b>", LimeClipboardFormat.FILE_LIST => ["theirs.txt"]];
		LimeClipboard.onUpdate.dispatch();
		Assert.same([HTML_FORMAT], clipboard.formats);
		Assert.equals("<b>theirs</b>", clipboard.getData(HTML_FORMAT));
		Assert.isNull(clipboard.getData("own"));

		clipboard.setData("own", 6);
		clipboard.setData(TEXT_FORMAT, "mine again");
		Assert.equals(1, Lambda.count(LimeClipboard.__items));
		// Beside another format, the text must not replace it
		clipboard.setData(HTML_FORMAT, "<b>mine</b>");
		clipboard.setData(TEXT_FORMAT, "mine as well");
		Assert.equals(2, Lambda.count(LimeClipboard.__items));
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
			#if flash
			raises(2007, "Error #2007: Parameter format must be non-null.", function() clipboard.setData(null, "a"));
			raises(2007, "Error #2007: Parameter data must be non-null.", function() clipboard.setData(ClipboardFormats.TEXT_FORMAT, null));
			raises(2007, "Error #2007: Parameter format must be non-null.", function() clipboard.clearData(null));
			raises(2007, "Error #2007: Parameter format must be non-null.",
				function() clipboard.setDataHandler(null, function():Dynamic return "a"));
			raises(2007, "Error #2007: Parameter handler must be non-null.",
				function() clipboard.setDataHandler(ClipboardFormats.TEXT_FORMAT, null));
			raises(1009, "Error #1009: Cannot access a property or method of a null object reference.", function() clipboard.getData(null));
			#else
			// OpenFL throws no error, as it never has. No data empties a text format, and nothing else changes
			clipboard.clear();
			clipboard.setData(ClipboardFormats.TEXT_FORMAT, "a");
			clipboard.setData(ClipboardFormats.URL_FORMAT, "b");
			Assert.isFalse(clipboard.setData(null, "a"));
			clipboard.clearData(null);
			Assert.isFalse(clipboard.setDataHandler(null, function():Dynamic return "a"));
			Assert.isFalse(clipboard.setDataHandler(ClipboardFormats.TEXT_FORMAT, null));
			Assert.isNull(clipboard.getData(null));
			Assert.isFalse(clipboard.setData(ClipboardFormats.URL_FORMAT, null));
			Assert.isFalse(clipboard.setData(ClipboardFormats.BITMAP_FORMAT, null));
			Assert.isFalse(clipboard.setData(ClipboardFormats.FILE_LIST_FORMAT, null));
			Assert.isFalse(clipboard.setData("com.example.own", null));
			Assert.equals(2, clipboard.formats.length);
			Assert.equals("a", clipboard.getData(ClipboardFormats.TEXT_FORMAT));
			Assert.isTrue(clipboard.setData(ClipboardFormats.TEXT_FORMAT, null));
			Assert.isFalse(clipboard.hasFormat(ClipboardFormats.TEXT_FORMAT));
			Assert.isNull(clipboard.getData(ClipboardFormats.TEXT_FORMAT));
			Assert.isTrue(clipboard.hasFormat(ClipboardFormats.URL_FORMAT));

			for (format in [ClipboardFormats.HTML_FORMAT, ClipboardFormats.RICH_TEXT_FORMAT])
			{
				clipboard.setData(format, "a");
				Assert.isTrue(clipboard.setData(format, null));
				Assert.isFalse(clipboard.hasFormat(format));

				// What is no text becomes text
				Assert.isTrue(clipboard.setData(format, 5));
				var text:Dynamic = clipboard.getData(format);
				Assert.isTrue((text is String));
				Assert.equals("5", text);
			}
			#end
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
