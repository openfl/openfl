package;

import openfl.events.Event;
import openfl.events.IMEEvent;
import openfl.events.TextEvent;
import openfl.geom.Rectangle;
import openfl.text.ime.CompositionAttributeRange;
import openfl.text.ime.IIMEClient;
import openfl.Vector;
import utest.Assert;
import utest.Test;

#if (!flash || haxe_ver >= 4.0)
// The expected values are what AIR 32 gives
class IMEEventTest extends Test
{
	public function test_constants()
	{
		Assert.equals("imeComposition", (IMEEvent.IME_COMPOSITION : String));
		Assert.equals("imeStartComposition", (IMEEvent.IME_START_COMPOSITION : String));
	}

	public function test_new_()
	{
		var event = new IMEEvent("type");
		Assert.equals("type", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.equals("", event.text);
		Assert.isNull(event.imeClient);

		var client:IIMEClient = new NoClient();
		event = new IMEEvent(IMEEvent.IME_START_COMPOSITION, true, true, "abc", client);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals("abc", event.text);
		Assert.equals(client, event.imeClient);
		event.imeClient = null;
		Assert.isNull(event.imeClient);

		var plain:Event = event;
		Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (plain, TextEvent));
	}

	public function test_clone()
	{
		var client:IIMEClient = new NoClient();
		var event = new IMEEvent(IMEEvent.IME_START_COMPOSITION, true, true, "abc", client);
		var plain:Event = event.clone();
		Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (plain, IMEEvent));
		var clone:IMEEvent = cast plain;
		Assert.isFalse(clone == event);
		Assert.equals("imeStartComposition", clone.type);
		Assert.isTrue(clone.bubbles);
		Assert.isTrue(clone.cancelable);
		Assert.equals("abc", clone.text);
		Assert.equals(client, clone.imeClient);
	}

	public function test_toString()
	{
		Assert.equals('[IMEEvent type="imeComposition" bubbles=false cancelable=true eventPhase=2 text="abc" imeClient=null]',
			new IMEEvent(IMEEvent.IME_COMPOSITION, false, true, "abc").toString());
	}
}

private class NoClient implements IIMEClient
{
	#if flash
	@:flash.property public var compositionEndIndex(get, never):Int;
	@:flash.property public var compositionStartIndex(get, never):Int;
	@:flash.property public var selectionActiveIndex(get, never):Int;
	@:flash.property public var selectionAnchorIndex(get, never):Int;
	@:flash.property public var verticalTextLayout(get, never):Bool;
	#else
	public var compositionEndIndex(get, never):Int;
	public var compositionStartIndex(get, never):Int;
	public var selectionActiveIndex(get, never):Int;
	public var selectionAnchorIndex(get, never):Int;
	public var verticalTextLayout(get, never):Bool;
	#end

	public function new() {}

	public function confirmComposition(text:String = null, preserveSelection:Bool = false):Void {}

	public function getTextBounds(startIndex:Int, endIndex:Int):Rectangle
	{
		return null;
	}

	public function getTextInRange(startIndex:Int, endIndex:Int):String
	{
		return null;
	}

	public function selectRange(anchorIndex:Int, activeIndex:Int):Void {}

	public function updateComposition(text:String, attributes:#if flash flash.Vector #else Vector #end<CompositionAttributeRange>, compositionStartIndex:Int,
		compositionEndIndex:Int):Void {}

	private function get_compositionEndIndex():Int
	{
		return 0;
	}

	private function get_compositionStartIndex():Int
	{
		return 0;
	}

	private function get_selectionActiveIndex():Int
	{
		return 0;
	}

	private function get_selectionAnchorIndex():Int
	{
		return 0;
	}

	private function get_verticalTextLayout():Bool
	{
		return false;
	}
}
#end
