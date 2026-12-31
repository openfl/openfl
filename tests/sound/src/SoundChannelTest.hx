package;

import openfl.media.SoundChannel;
import utest.Assert;
import utest.Test;

class SoundChannelTest extends Test
{
	public function test_leftPeak()
	{
		Assert.isTrue(true);
	}

	public function test_position()
	{
		Assert.isTrue(true);
	}

	public function test_rightPeak()
	{
		Assert.isTrue(true);
	}

	public function test_soundTransform()
	{
		Assert.isTrue(true);
	}

	public function test_new_()
	{
		Assert.isTrue(true);
	}

	public function test_stop()
	{
		Assert.isTrue(true);
	}

	#if !flash
	@:access(openfl.media.SoundChannel)
	public function test_stop_withoutSound()
	{
		// What new SoundChannel() gives in ActionScript
		var channel = new SoundChannel(null);
		channel.stop();
		channel.stop();
		Assert.equals(1.0, channel.soundTransform.volume);
	}
	#end
}
