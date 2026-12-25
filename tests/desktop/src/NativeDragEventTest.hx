package;

import openfl.desktop.Clipboard;
import openfl.desktop.NativeDragActions;
import openfl.desktop.NativeDragOptions;
import openfl.display.Sprite;
import openfl.events.NativeDragEvent;
import utest.Assert;
import utest.Test;

/**
	The expected values are those of AIR 32.
**/
class NativeDragEventTest extends Test
{
	public function test_types()
	{
		Assert.equals("nativeDragComplete", (NativeDragEvent.NATIVE_DRAG_COMPLETE : String));
		Assert.equals("nativeDragDrop", (NativeDragEvent.NATIVE_DRAG_DROP : String));
		Assert.equals("nativeDragEnter", (NativeDragEvent.NATIVE_DRAG_ENTER : String));
		Assert.equals("nativeDragExit", (NativeDragEvent.NATIVE_DRAG_EXIT : String));
		Assert.equals("nativeDragOver", (NativeDragEvent.NATIVE_DRAG_OVER : String));
		Assert.equals("nativeDragStart", (NativeDragEvent.NATIVE_DRAG_START : String));
		Assert.equals("nativeDragUpdate", (NativeDragEvent.NATIVE_DRAG_UPDATE : String));
	}

	public function test_actions()
	{
		Assert.equals("copy", Std.string(NativeDragActions.COPY));
		Assert.equals("link", Std.string(NativeDragActions.LINK));
		Assert.equals("move", Std.string(NativeDragActions.MOVE));
		Assert.equals("none", Std.string(NativeDragActions.NONE));
	}

	public function test_options()
	{
		var options = new NativeDragOptions();
		Assert.isTrue(options.allowCopy);
		Assert.isTrue(options.allowLink);
		Assert.isTrue(options.allowMove);
		Assert.equals("[NativeDragOptions allowCopy=true,allowMove=true,allowLink=true]", options.toString());

		options.allowMove = false;
		Assert.equals("[NativeDragOptions allowCopy=true,allowMove=false,allowLink=true]", options.toString());

		options.allowCopy = false;
		options.allowMove = true;
		options.allowLink = false;
		Assert.equals("[NativeDragOptions allowCopy=false,allowMove=true,allowLink=false]", options.toString());
	}

	public function test_new_defaults()
	{
		var event = new NativeDragEvent(NativeDragEvent.NATIVE_DRAG_DROP);
		Assert.equals("nativeDragDrop", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.isTrue(Math.isNaN(event.localX));
		Assert.isTrue(Math.isNaN(event.localY));
		Assert.isNull(event.relatedObject);
		Assert.isNull(event.clipboard);
		Assert.isNull(event.allowedActions);
		Assert.isNull(event.dropAction);
		Assert.isFalse(event.controlKey);
		Assert.isFalse(event.ctrlKey);
		Assert.isFalse(event.altKey);
		Assert.isFalse(event.shiftKey);
		Assert.isFalse(event.commandKey);
		Assert.isFalse(event.buttonDown);
		Assert.equals('[NativeDragEvent type="nativeDragDrop" bubbles=false cancelable=true localX=NaN localY=NaN stageX=NaN stageY=NaN relatedObject=null clipboard=null allowedActions=null dropAction=null controlKey=false altKey=false shiftKey=false commandKey=false]',
			// As Neko writes it on Windows and on Linux
			StringTools.replace(StringTools.replace(event.toString(), "-nan(ind)", "NaN"), "-nan", "NaN"));
	}

	public function test_new_andClone()
	{
		var clipboard = Clipboard.generalClipboard;
		var options = new NativeDragOptions();
		var object = new Sprite();
		var event = new NativeDragEvent(NativeDragEvent.NATIVE_DRAG_OVER, true, false, 1.5, 2.5, object, clipboard, options, cast "any", true, false, true,
			false);
		var clone:NativeDragEvent = cast event.clone();
		Assert.isFalse(event == clone);

		for (event in [event, clone])
		{
			Assert.equals("nativeDragOver", event.type);
			Assert.isTrue(event.bubbles);
			Assert.isFalse(event.cancelable);
			Assert.equals(1.5, event.localX);
			Assert.equals(2.5, event.localY);
			Assert.isTrue(event.relatedObject == object);
			Assert.isTrue(event.clipboard == clipboard);
			Assert.isTrue(event.allowedActions == options);
			Assert.equals("any", Std.string(event.dropAction));
			Assert.isTrue(event.controlKey);
			Assert.isFalse(event.ctrlKey);
			Assert.isFalse(event.altKey);
			Assert.isTrue(event.shiftKey);
			Assert.isFalse(event.commandKey);
		}

		event = new NativeDragEvent(NativeDragEvent.NATIVE_DRAG_OVER, false, true, 0, 0, null, null, null, null, false, true, false, true);

		for (event in [event, cast(event.clone(), NativeDragEvent)])
		{
			Assert.isFalse(event.controlKey);
			Assert.isTrue(event.altKey);
			Assert.isFalse(event.shiftKey);
			Assert.isTrue(event.commandKey);
			Assert.equals(0, event.localX);
		}
	}
}
