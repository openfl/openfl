package;

#if (sys || air)
import openfl.display.BitmapData;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;
#if !air
import openfl.text.StageText;
#end

class StageTextTest extends Test
{
	public function test_defaults()
	{
		var text = new StageText();
		var family = "Times New Roman";
		#if air
		// AIR has the Mac's own font there
		if (openfl.system.Capabilities.os.indexOf("Mac") == 0) family = "Times Roman";
		#end
		Assert.equals(family, text.fontFamily);
		Assert.equals(12, text.fontSize);
		Assert.equals(0, text.color);
		Assert.equals("", text.text);
		Assert.equals("en", text.locale);
		Assert.equals(0, text.maxChars);
		Assert.isNull(text.restrict);
		Assert.isNull(text.stage);
		Assert.isTrue(text.editable);
		Assert.isTrue(text.visible);
		Assert.isFalse(text.multiline);
		Assert.isFalse(text.displayAsPassword);
		Assert.isTrue(text.viewPort.equals(new Rectangle()));
	}

	public function test_fontFamily()
	{
		var text = new StageText();
		text.fontFamily = "Arial";
		Assert.equals("Arial", text.fontFamily);
		text.fontFamily = null;
		Assert.equals("Arial", text.fontFamily);
		text.fontFamily = "";
		Assert.equals("Arial", text.fontFamily);
	}

	public function test_fontSize()
	{
		var text = new StageText();
		for (sizes in [[0, 1], [-1, 1], [1, 1], [2, 2], [1000, 1000]])
		{
			text.fontSize = sizes[0];
			Assert.equals(sizes[1], text.fontSize);
		}
	}

	public function test_color()
	{
		var text = new StageText();
		text.color = 0xFF112233;
		Assert.equals(0x112233, text.color);
	}

	public function test_viewPort()
	{
		var text = new StageText();
		var rect = new Rectangle(-1.5, 2, 3, 4.5);
		text.viewPort = rect;
		rect.x = 9;
		text.viewPort.width = 8;
		Assert.isTrue(text.viewPort.equals(new Rectangle(-1.5, 2, 3, 4.5)));

		throws(function() text.viewPort = null, TypeError, 2007);
		throws(function() text.viewPort = new Rectangle(0, 0, -1, 5), ArgumentError, 2004);
		throws(function() text.viewPort = new Rectangle(0, 0, 5, -1), ArgumentError, 2004);
		text.viewPort = new Rectangle(0, 0, 0, 0);
		Assert.equals(0, text.viewPort.width);
	}

	public function test_drawViewPortToBitmapData()
	{
		var text = new StageText();
		text.viewPort = new Rectangle(5, 6, 20, 10);
		throws(function() text.drawViewPortToBitmapData(null), TypeError, 2007);
		throws(function() text.drawViewPortToBitmapData(new BitmapData(19, 10)), ArgumentError, 2004);
		throws(function() text.drawViewPortToBitmapData(new BitmapData(20, 11)), ArgumentError, 2004);
	}

	public function test_selectRange()
	{
		var text = new StageText();
		text.text = "abcdef";
		for (range in [[1, 3, 1, 3], [4, 2, 2, 4], [-1, 30, 0, 6], [3, 3, 3, 3]])
		{
			text.selectRange(range[0], range[1]);
			Assert.equals(range[2], text.selectionAnchorIndex);
			Assert.equals(range[3], text.selectionActiveIndex);
		}
	}

	public function test_dispose()
	{
		var text = new StageText();
		text.dispose();
		throws(function() text.dispose(), Error, 3694);
		throws(function() text.text = "a", Error, 3694);
		throws(function() text.fontSize++, Error, 3694);
		throws(function() text.viewPort = new Rectangle(), Error, 3694);
		throws(function() text.assignFocus(), Error, 3694);
		throws(function() text.selectRange(0, 0), Error, 3694);
	}

	public function test_dispose_inAListener()
	{
		#if flash
		var stage = openfl.Lib.current.stage;
		#elseif lime
		var stage = TestStage.create();
		#else
		var stage:openfl.display.Stage = null;
		#end
		if (stage == null)
		{
			Assert.pass();
			return;
		}

		// the program closes the form, and the listener has done it already
		var text = new StageText();
		text.viewPort = new Rectangle(0, 0, 100, 20);
		text.stage = stage;
		text.assignFocus();
		var count = 0;
		text.addEventListener(openfl.events.FocusEvent.FOCUS_OUT, function(_)
		{
			count++;
			text.dispose();
		});
		text.dispose();
		#if !flash
		Assert.equals(1, count);
		#end
		throws(function() text.dispose(), Error, 3694);

		#if !flash
		text = new StageText();
		text.viewPort = new Rectangle(0, 0, 100, 20);
		text.addEventListener(openfl.events.Event.COMPLETE, function(_) text.dispose());
		text.stage = stage;
		throws(function() text.dispose(), Error, 3694);
		TestStage.dispose(stage);
		#end
	}

	private function throws(call:Void->Void, type:Class<Dynamic>, id:Int, ?pos:haxe.PosInfos):Void
	{
		try
		{
			call();
			Assert.fail("nothing is thrown", pos);
		}
		catch (error:Error)
		{
			Assert.isOfType(error, type, pos);
			Assert.equals(id, error.errorID, pos);
		}
	}
}

#if air
// Haxe's externs of Flash don't have the class
@:native("flash.text.StageText") extern class StageText extends openfl.events.EventDispatcher
{
	public var color:UInt;
	public var displayAsPassword:Bool;
	public var editable:Bool;
	public var fontFamily:String;
	public var fontSize:Int;
	public var locale:String;
	public var maxChars:Int;
	public var multiline(default, never):Bool;
	public var restrict:String;
	public var selectionActiveIndex(default, never):Int;
	public var selectionAnchorIndex(default, never):Int;
	public var stage:openfl.display.Stage;
	public var text:String;
	public var viewPort:Rectangle;
	public var visible:Bool;
	public function new(initOptions:Dynamic = null);
	public function assignFocus():Void;
	public function dispose():Void;
	public function drawViewPortToBitmapData(bitmapData:BitmapData):Void;
	public function selectRange(anchorIndex:Int, activeIndex:Int):Void;
}
#end
#end
