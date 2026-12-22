package;

import openfl.desktop.Clipboard;
import openfl.desktop.NativeDragActions;
import openfl.desktop.NativeDragManager;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.events.NativeDragEvent;
import utest.Assert;
import utest.Test;

/**
	What NativeDragManager does while no drag goes on. The expected values are
	those of AIR 32.
**/
class NativeDragManagerTest extends Test
{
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
			Assert.equals(message, error.message);
		}
	}

	private function checkNoDrag():Void
	{
		Assert.isFalse(NativeDragManager.isDragging);
		Assert.isNull(NativeDragManager.dragInitiator);
		Assert.equals("none", Std.string(NativeDragManager.dropAction));
	}

	#if (!flash && lime < "8.4.0")
	public function test_isSupported_withAnOlderLime()
	{
		Assert.isFalse(NativeDragManager.isSupported);
	}
	#end

	public function test_withoutADrag()
	{
		checkNoDrag();

		NativeDragManager.dropAction = NativeDragActions.MOVE;
		checkNoDrag();

		NativeDragManager.acceptDragDrop(new Sprite());
		checkNoDrag();
	}

	public function test_anEventMadeByHand()
	{
		var object = new Sprite();
		var calls = 0;
		object.addEventListener(NativeDragEvent.NATIVE_DRAG_DROP, function(event:NativeDragEvent):Void
		{
			calls++;
			NativeDragManager.acceptDragDrop(object);
			NativeDragManager.dropAction = NativeDragActions.COPY;
			checkNoDrag();
		});
		object.dispatchEvent(new NativeDragEvent(NativeDragEvent.NATIVE_DRAG_DROP));
		Assert.equals(1, calls);
	}

	#if !flash
	public function test_acceptDragDrop_withoutADragKeepsNothing()
	{
		NativeDragManager.acceptDragDrop(new Sprite());
		Assert.isNull(@:privateAccess NativeDragManager.__acceptedBy);
	}
	#end

	public function test_acceptDragDrop_ofNull()
	{
		raises(2007, "Error #2007: Parameter target must be non-null.", function() NativeDragManager.acceptDragDrop(null));
	}

	public function test_doDrag_withoutAClipboardOfItsOwn()
	{
		var object = new Sprite();
		raises(2007, "Error #2007: Parameter clipboard must be non-null.", function() NativeDragManager.doDrag(object, null));
		raises(3208, "Error #3208: Attempt to access invalid clipboard.", function() NativeDragManager.doDrag(object, Clipboard.generalClipboard));
		checkNoDrag();
	}
}
