package;

import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.media.SoundTransform;
import utest.Assert;
import utest.Test;

class SpriteTest extends Test
{
	public function test_new_()
	{
		var sprite = new Sprite();

		Assert.isFalse(sprite.buttonMode);
		Assert.isTrue(sprite.useHandCursor);
	}

	public function test_buttonMode()
	{
		var sprite = new Sprite();

		Assert.isFalse(sprite.buttonMode);

		sprite.buttonMode = true;

		Assert.isTrue(sprite.buttonMode);
	}

	public function test_graphics()
	{
		var sprite = new Sprite();

		var g1 = sprite.graphics;
		var g2 = sprite.graphics;

		Assert.notNull(g1);
		Assert.notNull(g2);

		Assert.equals(g1, g2);
	}

	public function test_hitArea()
	{
		// TODO: Confirm functionality

		var sprite = new Sprite();
		var exists = sprite.hitArea;

		Assert.isNull(exists);
	}

	public function test_useHandCursor()
	{
		// TODO: Confirm functionality

		var sprite = new Sprite();
		var exists = sprite.useHandCursor;

		Assert.isTrue(exists);
	}

	public function test_startDrag()
	{
		// TODO: Confirm functionality

		var sprite = new Sprite();
		var exists = sprite.startDrag;

		Assert.notNull(exists);
	}

	public function test_stopDrag()
	{
		// TODO: Confirm functionality

		var sprite = new Sprite();
		var exists = sprite.stopDrag;

		Assert.notNull(exists);
	}

	public function test_soundTransform_levels()
	{
		// As in AIR 32
		var transform = new SoundTransform(1, 0);
		transform.leftToRight = 0.5;
		var sprite = new Sprite();
		sprite.soundTransform = transform;
		var button = new SimpleButton();
		button.soundTransform = transform;
		for (copy in [sprite.soundTransform, button.soundTransform])
		{
			Assert.equals(0.5, copy.leftToRight);
			Assert.equals(1, copy.leftToLeft);
			Assert.equals(1, copy.rightToRight);
			Assert.equals(0, copy.rightToLeft);
			Assert.equals(0, copy.pan);
			Assert.isFalse(copy == transform);
		}
		sprite.soundTransform.leftToRight = 1;
		Assert.equals(0.5, sprite.soundTransform.leftToRight);
	}

	public function test_soundTransform()
	{
		var sprite = new Sprite();
		Assert.notNull(sprite.soundTransform);
		Assert.equals(1.0, sprite.soundTransform.volume);

		var soundTransform = new SoundTransform(0.5);
		sprite.soundTransform = soundTransform;
		Assert.equals(0.5, sprite.soundTransform.volume);

		// the sprite has a copy, which changes only when another one is set
		soundTransform.volume = 0.25;
		Assert.equals(0.5, sprite.soundTransform.volume);
	}
}
