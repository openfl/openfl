package;

import openfl.Lib;
import openfl.display.FocusDirection;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.StageAspectRatio;
import openfl.errors.ArgumentError;
import openfl.events.FocusEvent;
import utest.Assert;
import utest.Test;

/**
	The expected values are those of AIR 32 on Windows.
**/
class StageFocusTest extends Test
{
	private var log:Array<String>;
	private var root:Sprite;
	private var stage:Stage;

	public function setup()
	{
		stage = #if flash Lib.current.stage #else TestStage.get() #end;
		root = new Sprite();
		stage.addChild(root);
		stage.focus = null;
		log = [];
		root.addEventListener(FocusEvent.FOCUS_IN, root_onFocus);
		root.addEventListener(FocusEvent.FOCUS_OUT, root_onFocus);
	}

	public function teardown()
	{
		stage.focus = null;
		stage.removeChild(root);
	}

	private function root_onFocus(event:FocusEvent):Void
	{
		var related:Sprite = cast event.relatedObject;
		Assert.isTrue(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isFalse(event.shiftKey);
		log.push([
			event.type,
			cast(event.target, Sprite).name,
			related != null ? related.name : "null",
			Std.string(event.direction)
		].join(" "));
	}

	private function object(name:String):Sprite
	{
		var object = new Sprite();
		object.name = name;
		root.addChild(object);
		return object;
	}

	private function refuses(call:Void->Void):Void
	{
		try
		{
			call();
			Assert.fail("Nothing was thrown");
		}
		catch (error:ArgumentError)
		{
			Assert.equals(2004, error.errorID);
			Assert.equals("Error #2004: One of the parameters is invalid.", error.message);
		}
	}

	public function test_assignFocus()
	{
		var a = object("a");
		var b = object("b");

		stage.focus = a;
		stage.assignFocus(b, FocusDirection.TOP);
		Assert.isTrue(stage.focus == b);
		// It has the focus, so nothing changes
		stage.assignFocus(b, FocusDirection.BOTTOM);
		stage.assignFocus(a, FocusDirection.BOTTOM);
		stage.assignFocus(b, FocusDirection.NONE);
		stage.assignFocus(null, FocusDirection.TOP);
		Assert.isNull(stage.focus);
		Assert.equals([
			"focusIn a null none",
			"focusOut a b none",
			"focusIn b a top",
			"focusOut b a none",
			"focusIn a b bottom",
			"focusOut a b none",
			"focusIn b a none",
			"focusOut b null none"
		].join("\n"), log.join("\n"));
	}

	public function test_assignFocus_ofAnObjectOffTheStage()
	{
		var object = new Sprite();
		stage.assignFocus(object, FocusDirection.NONE);
		Assert.isTrue(stage.focus == object);
	}

	public function test_assignFocus_fromNoDirection()
	{
		var a = object("a");
		refuses(function() stage.assignFocus(a, cast "xx"));
		refuses(function() stage.assignFocus(a, null));
		Assert.isNull(stage.focus);
		Assert.equals(0, log.length);
	}

	public function test_FocusEvent_direction()
	{
		Assert.equals("top", Std.string(FocusDirection.TOP));
		Assert.equals("bottom", Std.string(FocusDirection.BOTTOM));
		Assert.equals("none", Std.string(FocusDirection.NONE));

		var event = new FocusEvent(FocusEvent.FOCUS_IN, true, false);
		Assert.equals("none", Std.string(event.direction));
		Assert.equals('[FocusEvent type="focusIn" bubbles=true cancelable=false eventPhase=2 relatedObject=null shiftKey=false keyCode=0 direction="none"]'.split(" eventPhase=2").join(""),
			event.toString().split(" eventPhase=2").join(""));

		event.direction = FocusDirection.TOP;
		Assert.equals("top", Std.string(cast(event.clone(), FocusEvent).direction));
		Assert.isTrue(event.toString().indexOf('direction="top"]') > -1);

		#if !flash
		// Lime's extern for AIR lacks this parameter
		event = new FocusEvent(FocusEvent.FOCUS_IN, true, false, null, false, 0, FocusDirection.BOTTOM);
		Assert.equals("bottom", Std.string(event.direction));
		#end
	}

	public function test_setAspectRatio()
	{
		Assert.equals("any", Std.string(StageAspectRatio.ANY));
		Assert.equals("landscape", Std.string(StageAspectRatio.LANDSCAPE));
		Assert.equals("portrait", Std.string(StageAspectRatio.PORTRAIT));

		var width = stage.stageWidth;
		var height = stage.stageHeight;

		for (aspectRatio in ([StageAspectRatio.ANY, StageAspectRatio.LANDSCAPE, StageAspectRatio.PORTRAIT] : Array<StageAspectRatio>))
		{
			stage.setAspectRatio(aspectRatio);
			Assert.equals(width, stage.stageWidth);
			Assert.equals(height, stage.stageHeight);
		}

		refuses(function() stage.setAspectRatio(cast "xx"));
		refuses(function() stage.setAspectRatio(null));
	}
}
