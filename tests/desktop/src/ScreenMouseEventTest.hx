package;

import openfl.display.Screen;
import openfl.events.ScreenMouseEvent;
import utest.Assert;
import utest.Test;

/**
	The expected values are those of AIR 32 on Windows.
**/
class ScreenMouseEventTest extends Test
{
	public function test_toString()
	{
		var event = new ScreenMouseEvent(ScreenMouseEvent.MOUSE_UP, false, true, 1, 2, true);
		Assert.equals('[ScreenMouseEvent type="mouseUp" bubbles=false cancelable=true screenX=1 screenY=2 ctrlKey=true altKey=false shiftKey=false buttonDown=false commandKey=false controlKey=false]',
			event.toString());
		event = new ScreenMouseEvent(ScreenMouseEvent.CLICK, true, false, -3, 4.5, false, true, true, true, true, true);
		Assert.equals('[ScreenMouseEvent type="click" bubbles=true cancelable=false screenX=-3 screenY=4.5 ctrlKey=false altKey=true shiftKey=true buttonDown=true commandKey=true controlKey=true]',
			event.toString());
	}

	public function test_Screen_colorDepth()
	{
		if (Screen.screens.length == 0)
		{
			Assert.pass("Without an application there is no screen");
			return;
		}

		Assert.equals(32, Screen.mainScreen.colorDepth);
	}
}
