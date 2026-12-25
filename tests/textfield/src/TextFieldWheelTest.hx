package;

import openfl.events.MouseEvent;
import openfl.text.TextField;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.Lib;
#if lime
import lime.ui.MouseWheelMode;
#end
#end

class TextFieldWheelTest extends Test
{
	private function makeField():TextField
	{
		var field = new TextField();
		field.width = 200;
		field.height = 100;
		field.multiline = true;
		field.text = [for (i in 1...201) "line " + i].join("\n");
		return field;
	}

	public function test_delta()
	{
		#if flash
		// AIR scrolls for the wheel itself only, and not for an event that a program dispatches
		Assert.pass();
		#else
		var field = makeField();
		Assert.equals(1, field.scrollV);
		field.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_WHEEL, true, false, 0, 0, null, false, false, false, false, -3));
		Assert.equals(4, field.scrollV);
		field.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_WHEEL, true, false, 0, 0, null, false, false, false, false, 2));
		Assert.equals(2, field.scrollV);
		field.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_WHEEL, true, false, 0, 0, null, false, false, false, false, 5));
		Assert.equals(1, field.scrollV);
		#end
	}

	#if (lime && !flash)
	// Turns the wheel over a field on the stage, and gives the lines that it scrolled and the `delta` values of the events
	private function turn(mode:MouseWheelMode, values:Array<Float>, ?listener:MouseEvent->Void):{lines:Array<Int>, deltas:Array<Int>, page:Int}
	{
		var stage = Lib.current.stage;
		var field = makeField();
		stage.addChild(field);
		field.scrollV = 100;
		var page = field.bottomScrollV - field.scrollV + 1;
		stage.window.onMouseMove.dispatch(20, 20);

		var deltas = [];
		field.addEventListener(MouseEvent.MOUSE_WHEEL, function(event:MouseEvent) deltas.push(event.delta));
		if (listener != null) stage.addEventListener(MouseEvent.MOUSE_WHEEL, listener, true);

		var lines = [];
		for (value in values)
		{
			var before = field.scrollV;
			stage.window.onMouseWheel.dispatch(0, value, mode);
			lines.push(field.scrollV - before);
		}

		if (listener != null) stage.removeEventListener(MouseEvent.MOUSE_WHEEL, listener, true);
		stage.removeChild(field);
		return {lines: lines, deltas: deltas, page: page};
	}

	public function test_units()
	{
		if (Lib.current.stage == null)
		{
			Assert.pass();
			return;
		}

		var scale = Lib.current.stage.window.scale;

		var result = turn(LINES, [-3, 3, 1]);
		Assert.same([3, -3, -1], result.lines);
		Assert.same([-3, 3, 1], result.deltas);

		// The `delta` value stays in pixels
		result = turn(PIXELS, [-100 / scale, 200 / scale]);
		Assert.same([3, -6], result.lines);
		Assert.same([-100, 200], result.deltas);

		result = turn(PAGES, [-1, 1]);
		Assert.isTrue(result.page > 1);
		Assert.same([result.page, -result.page], result.lines);
		Assert.same([-1, 1], result.deltas);
	}

	public function test_smallSteps()
	{
		if (Lib.current.stage == null)
		{
			Assert.pass();
			return;
		}

		// Half a line each, which counts until the wheel turns the other way
		var step = 50 / 3 / Lib.current.stage.window.scale;
		var result = turn(PIXELS, [-step, -step * 1.01, -step, step * 1.01, step]);
		Assert.same([0, 1, 0, 0, -1], result.lines);

		result = turn(UNKNOWN, [-0.5, -0.5, -1]);
		Assert.same([0, 1, 1], result.lines);
	}

	public function test_changedDelta()
	{
		if (Lib.current.stage == null)
		{
			Assert.pass();
			return;
		}

		var result = turn(PIXELS, [-100, 100], function(event) event.delta = event.delta < 0 ? -2 : 2);
		Assert.same([2, -2], result.lines);
	}
	#end
}
