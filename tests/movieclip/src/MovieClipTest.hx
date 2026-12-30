package;

import openfl.display.MovieClip;
import utest.Assert;
import utest.Test;

class MovieClipTest extends Test
{
	public function test_currentFrame()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.currentFrame;

		Assert.notNull(exists);
	}

	public function test_currentFrameLabel()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.currentFrameLabel;

		Assert.isNull(exists);
	}

	public function test_currentLabel()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.currentLabel;

		Assert.isNull(exists);
	}

	public function test_currentLabels()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.currentLabels;

		Assert.notNull(exists);
	}

	public function test_enabled()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.enabled;

		Assert.isTrue(exists);
	}

	#if !flash
	public function test_frameScriptOfOneFrame()
	{
		var scripts = 0;
		var clip = new MovieClip();
		clip.attachTimeline(new OneFrameTimeline(function() scripts++));
		Assert.equals(0, scripts);
		for (i in 0...3) @:privateAccess clip.__enterFrame(16);
		Assert.equals(1, scripts);
		Assert.isFalse(clip.isPlaying);
		clip.gotoAndStop(1);
		Assert.equals(2, scripts);

		// without a script, and without a timeline
		clip = new MovieClip();
		clip.attachTimeline(new OneFrameTimeline(null));
		@:privateAccess clip.__enterFrame(16);
		clip = new MovieClip();
		clip.addFrameScript(0, function() scripts++);
		@:privateAccess clip.__enterFrame(16);
		Assert.equals(2, scripts);
	}

	public function test_attachTimeline_playOverridden()
	{
		// It starts the timeline, and does not call what the program has made of play()
		var clip = new CountingClip();
		clip.attachTimeline(new OneFrameTimeline(null));
		Assert.equals(0, clip.numPlayed);
		clip.play();
		Assert.equals(1, clip.numPlayed);
	}
	#end

	public function test_framesLoaded()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.framesLoaded;

		Assert.notNull(exists);
	}

	public function test_trackAsMenu()
	{
		// as in AIR 32
		var movieClip = new MovieClip();
		Assert.isFalse(movieClip.trackAsMenu);
		movieClip.trackAsMenu = true;
		Assert.isTrue(movieClip.trackAsMenu);
	}

	public function test_totalFrames()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.totalFrames;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		var clip = new MovieClip();

		#if flash
		Assert.equals(0, clip.currentFrame);
		Assert.equals(1, clip.totalFrames);
		#else
		Assert.equals(1, clip.currentFrame);
		Assert.equals(1, clip.totalFrames);
		#end

		Assert.equals(0, clip.currentLabels.length);

		Assert.equals(true, clip.enabled);
	}

	public function test_gotoAndPlay()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.gotoAndPlay;

		Assert.notNull(exists);
	}

	public function test_gotoAndStop()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.gotoAndStop;

		Assert.notNull(exists);
	}

	public function test_nextFrame()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.nextFrame;

		Assert.notNull(exists);
	}

	public function test_play()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.play;

		Assert.notNull(exists);
	}

	public function test_prevFrame()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.prevFrame;

		Assert.notNull(exists);
	}

	public function test_stop()
	{
		// TODO: Confirm functionality

		var movieClip = new MovieClip();
		var exists = movieClip.stop;

		Assert.notNull(exists);
	}
}

#if !flash
private class OneFrameTimeline extends openfl.display.Timeline
{
	public function new(script:Void->Void)
	{
		super();
		scenes = [new openfl.display.Scene("", [], 1)];
		if (script != null) scripts = [new openfl.display.FrameScript(function(_) script(), 1)];
	}
}

private class CountingClip extends MovieClip
{
	public var numPlayed:Int = 0;

	public override function play():Void
	{
		numPlayed++;
		super.play();
	}
}
#end
