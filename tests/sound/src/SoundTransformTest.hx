package;

import openfl.media.SoundTransform;
import utest.Assert;
import utest.Test;

/**
	The expected values are those of AIR 32. `pan` is worked out from
	`leftToLeft` there, so it is a little beside the number that was set.
**/
class SoundTransformTest extends Test
{
	// NaN is written differently from target to target
	private function levels(expected:Array<Float>, transform:SoundTransform):Void
	{
		var given = [transform.leftToLeft, transform.leftToRight, transform.rightToRight, transform.rightToLeft];
		for (i in 0...4)
		{
			var isSame = Math.isNaN(expected[i]) ? Math.isNaN(given[i]) : expected[i] == given[i] || Math.abs(expected[i] - given[i]) < 1e-12;
			Assert.isTrue(isSame, "expected " + expected + " but it is " + given);
		}
	}

	public function test_new_()
	{
		var transform = new SoundTransform();
		Assert.equals(1, transform.volume);
		Assert.equals(0, transform.pan);
		levels([1, 0, 1, 0], transform);

		transform = new SoundTransform(0.5, -1);
		Assert.equals(0.5, transform.volume);
		Assert.floatEquals(-1, transform.pan, 1e-12);
		levels([Math.sqrt(2), 0, 0, 0], transform);
		levels([0, 0, Math.sqrt(2), 0], new SoundTransform(0, 1));
	}

	public function test_pan()
	{
		var transform = new SoundTransform(0.3);
		for (pan in [-1, -0.75, -0.5, -0.1, 0, 0.25, 0.9, 1])
		{
			transform.pan = pan;
			levels([Math.sqrt(1 - pan), 0, Math.sqrt(1 + pan), 0], transform);
			Assert.floatEquals(pan, transform.pan, #if flash 1e-12 #else 0 #end);
			Assert.floatEquals(pan, transform.clone().pan, #if flash 1e-12 #else 0 #end);
			Assert.equals(0.3, transform.volume);
		}

		// These come back as they are
		transform.pan = 1;
		Assert.equals(1, transform.pan);
		transform.pan = 0;
		Assert.equals(0, transform.pan);
	}

	public function test_pan_beyond()
	{
		var none = #if flash Math.NaN #else 0 #end;
		var transform = new SoundTransform(1, 1.5);
		levels([none, 0, Math.sqrt(2.5), 0], transform);
		#if flash
		Assert.isTrue(Math.isNaN(transform.pan));
		#else
		Assert.equals(1.5, transform.pan);
		// As a program does that turns it further and further
		transform.pan = 0.95;
		transform.pan += 0.1;
		if (transform.pan > 1) transform.pan = 1;
		Assert.equals(1, transform.pan);
		levels([0, 0, Math.sqrt(2), 0], transform);
		#end
		transform.pan = -3;
		levels([2, 0, none, 0], transform);
		Assert.equals(-3, transform.pan);
		transform.pan = Math.NaN;
		levels([Math.NaN, 0, Math.NaN, 0], transform);
		Assert.isTrue(Math.isNaN(transform.pan));
		transform.pan = Math.POSITIVE_INFINITY;
		levels([none, 0, Math.POSITIVE_INFINITY, 0], transform);
	}

	public function test_pan_takesCrossedLevelsBack()
	{
		var transform = new SoundTransform();
		transform.leftToRight = 0.5;
		transform.rightToLeft = 0.3;
		transform.pan = 0.5;
		levels([Math.sqrt(0.5), 0, Math.sqrt(1.5), 0], transform);
	}

	public function test_leftToLeft()
	{
		var transform = new SoundTransform();
		var pans = [];
		for (level in [0, 0.25, 0.5, 1, 1.5, 2, -1])
		{
			transform.leftToLeft = level;
			pans.push(transform.pan);
		}
		Assert.same([1, 0.9375, 0.75, 0, -1.25, -3, 0], pans);
		// The other side stays as it is
		Assert.equals(1, transform.rightToRight);
	}

	public function test_rightToRight()
	{
		var transform = new SoundTransform();
		transform.rightToRight = 0.25;
		Assert.equals(0, transform.pan);
		levels([1, 0, 0.25, 0], transform);
	}

	public function test_crossedLevels()
	{
		// With one side on the other there is no pan
		for (level in [0.25, -1, Math.NaN])
		{
			var transform = new SoundTransform(1, 0.75);
			transform.leftToRight = level;
			Assert.equals(0, transform.pan);
			levels([0.5, level, Math.sqrt(1.75), 0], transform);
			transform.leftToRight = 0;
			Assert.equals(0.75, transform.pan);
			transform.rightToLeft = level;
			Assert.equals(0, transform.pan);
			levels([0.5, 0, Math.sqrt(1.75), level], transform);
		}
	}

	public function test_volume()
	{
		var transform = new SoundTransform(1, 0.75);
		transform.volume = 0.25;
		Assert.equals(0.25, transform.volume);
		Assert.equals(0.75, transform.pan);
	}

	#if !flash
	public function test_pan_byName()
	{
		// As Actuate sets it, which ran with the variable that OpenFL 9.6 had
		var transform = new SoundTransform(0.3, -0.5);
		Assert.equals(-0.5, Reflect.field(transform, "pan"));
		Reflect.setField(transform, "pan", 0.75);
		Assert.equals(0.75, Reflect.field(transform, "pan"));
		var copy = transform.clone();
		levels([0.5, 0, Math.sqrt(1.75), 0], copy);
		Assert.equals(0.75, copy.pan);
		Assert.equals(0.75, Reflect.field(copy, "pan"));
		Assert.equals(0.75, transform.pan);
		levels([0.5, 0, Math.sqrt(1.75), 0], transform);

		Reflect.setProperty(transform, "pan", 0.25);
		Assert.floatEquals(0.25, transform.pan, 1e-12);
		Assert.floatEquals(0.25, Reflect.field(transform, "pan"), 1e-12);
		Assert.floatEquals(0.25, Reflect.getProperty(transform, "pan"), 1e-12);
		Reflect.setField(transform, "pan", Math.NaN);
		Assert.isTrue(Math.isNaN(transform.clone().pan));
	}

	public function test_pan_byName_isHeard()
	{
		var transform = new SoundTransform();
		Reflect.setField(transform, "pan", -1);
		var heard = @:privateAccess openfl.media.SoundMixer.__applySoundTransform(transform);
		Assert.floatEquals(-1, heard.pan, 1e-12);
		Assert.floatEquals(1, heard.volume, 1e-12);
	}

	public function test_levels_byName()
	{
		// They hold until the next pan, also one that is no number
		for (pan in [0.5, Math.NaN])
		{
			var transform = new SoundTransform(1, pan);
			for (name in ["leftToLeft", "leftToRight", "rightToLeft", "rightToRight", "volume"])
			{
				Reflect.setField(transform, name, 0.25);
				Assert.equals(0.25, Reflect.field(transform, name));
			}
			var copy = transform.clone();
			levels([0.25, 0.25, 0.25, 0.25], copy);
			Assert.equals(0.25, copy.volume);
			Assert.equals(0, copy.pan);
		}
	}
	#end
}
