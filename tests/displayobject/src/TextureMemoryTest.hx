package;

import utest.Assert;
import utest.Test;
#if (!flash && lime)
import openfl.Lib;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
#end

/**
	The memory of the textures that shapes and text are drawn with. It has to come back when they are not shown
	any more, and not when the garbage collector finds them, which does not know how large a texture is.
**/
class TextureMemoryTest extends Test
{
	#if (!flash && lime)
	private function stageWithContext():Stage
	{
		var stage = Lib.current.stage;
		return stage != null && stage.context3D != null && stage.window != null ? stage : null;
	}

	private function memory(stage:Stage):Int
	{
		DisplayObject3DRenderTest.render(stage);
		return stage.context3D.totalGPUMemory;
	}

	// A line that is a curve is drawn in software, into a texture as large as the shape
	private function shape(size:Float):Shape
	{
		var shape = new Shape();
		shape.graphics.lineStyle(3, 0x204060);
		shape.graphics.beginFill(0xFF8040);
		shape.graphics.drawCircle(size, size, size);
		return shape;
	}

	private function checkLeaving(object:DisplayObject, ?pos:haxe.PosInfos):Void
	{
		var stage = stageWithContext();

		if (stage == null)
		{
			Assert.pass("No window");
			return;
		}

		var before = memory(stage);

		for (i in 0...3)
		{
			stage.addChild(object);
			Assert.isTrue(memory(stage) > before, "no texture was made", pos);
			stage.removeChild(object);
			Assert.equals(before, memory(stage), null, pos);
		}
	}

	public function test_shapeLeavesTheStage()
	{
		checkLeaving(shape(60));
	}

	public function test_textLeavesTheStage()
	{
		var text = new TextField();
		text.text = "one, two, three";
		text.border = true;
		checkLeaving(text);
	}

	public function test_cachedObjectLeavesTheStage()
	{
		var cached = shape(60);
		cached.cacheAsBitmap = true;
		checkLeaving(cached);

		// a glow needs two more bitmaps than what it is drawn into
		var glowing = shape(40);
		glowing.filters = [new GlowFilter(0xFF, 1, 6, 6), new BlurFilter(4, 4)];
		checkLeaving(glowing);

		var container = new Sprite();
		container.addChild(glowing);
		container.filters = [new DropShadowFilter()];
		checkLeaving(container);
	}

	public function test_cachedObjectOnTheStage()
	{
		var stage = stageWithContext();

		if (stage == null)
		{
			Assert.pass("No window");
			return;
		}

		var before = memory(stage);
		var glowing = shape(20);
		stage.addChild(glowing);
		var plain = memory(stage) - before;

		for (i in 0...3)
		{
			glowing.filters = [new GlowFilter(0xFF, 1, 6, 6)];
			var filtered = memory(stage) - before;
			Assert.isTrue(filtered > plain);

			// larger ones take the place of its bitmaps
			glowing.scaleX = glowing.scaleY = 4;
			var large = memory(stage) - before;
			Assert.isTrue(large < 4 * (200 * 1.25 + 40) * (200 * 1.25 + 40) * 4 * 1.2, "as large as " + large);

			glowing.filters = null;
			glowing.scaleX = glowing.scaleY = 1;
			memory(stage);
			Assert.isTrue(memory(stage) - before < large / 2);
		}

		stage.removeChild(glowing);
		Assert.equals(before, memory(stage));
	}

	public function test_shapeGetsNothingToDraw()
	{
		var stage = stageWithContext();

		if (stage == null)
		{
			Assert.pass("No window");
			return;
		}

		var before = memory(stage);
		var shape = shape(60);
		stage.addChild(shape);
		Assert.isTrue(memory(stage) > before);
		shape.graphics.clear();
		Assert.equals(before, memory(stage));
		stage.removeChild(shape);
	}

	public function test_shapeGrows()
	{
		var stage = stageWithContext();

		if (stage == null)
		{
			Assert.pass("No window");
			return;
		}

		var before = memory(stage);
		var shape = shape(20);
		stage.addChild(shape);

		for (i in 0...12)
		{
			shape.scaleX = shape.scaleY = 1 + i * 0.5;
			var size = 40 * shape.scaleX;
			// It may take a quarter more each way, so as not to do this in each frame, and has room around it
			Assert.isTrue(memory(stage) - before < (size * 1.25 + 20) * (size * 1.25 + 20) * 4 * 1.2, "at scale " + shape.scaleX + ": " + (memory(stage) - before));
		}

		stage.removeChild(shape);
		Assert.equals(before, memory(stage));
	}
	#else
	public function test_none()
	{
		Assert.pass();
	}
	#end
}
