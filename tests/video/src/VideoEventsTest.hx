package;

import openfl.events.StageVideoAvailabilityEvent;
import openfl.events.StageVideoEvent;
import openfl.events.VideoEvent;
import openfl.events.VideoTextureEvent;
import openfl.media.StageVideoAvailability;
import openfl.media.StageVideoAvailabilityReason;
import openfl.media.VideoStatus;
import utest.Assert;
import utest.Test;

/**
	The expected values were read from Adobe AIR 32.
**/
class VideoEventsTest extends Test
{
	public function test_VideoEvent()
	{
		var event = new VideoEvent(VideoEvent.RENDER_STATE);
		Assert.equals("renderState", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.codecInfo);
		Assert.isNull(event.status);

		event = new VideoEvent("a", true, true, VideoEvent.RENDER_STATUS_ACCELERATED);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals("accelerated", event.status);
		Assert.equals("software", VideoEvent.RENDER_STATUS_SOFTWARE);
		Assert.equals("unavailable", VideoEvent.RENDER_STATUS_UNAVAILABLE);
		Assert.isTrue(StringTools.startsWith(event.toString(), "[Event type=\"a\" bubbles=true cancelable=true"));
	}

	public function test_StageVideoEvent()
	{
		var event = new StageVideoEvent(StageVideoEvent.RENDER_STATE);
		Assert.equals("renderState", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.codecInfo);
		Assert.isNull(event.colorSpace);
		Assert.isNull(event.status);

		event = new StageVideoEvent("a", true, true, "b", "c");
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals("b", event.status);
		Assert.equals("c", event.colorSpace);
		Assert.equals("accelerated", StageVideoEvent.RENDER_STATUS_ACCELERATED);
		Assert.equals("software", StageVideoEvent.RENDER_STATUS_SOFTWARE);
		Assert.equals("unavailable", StageVideoEvent.RENDER_STATUS_UNAVAILABLE);
		Assert.isTrue(StringTools.startsWith(event.toString(), "[Event type=\"a\" bubbles=true cancelable=true"));
	}

	public function test_StageVideoAvailabilityEvent()
	{
		var event = new StageVideoAvailabilityEvent(StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY);
		Assert.equals("stageVideoAvailability", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.availability);
		Assert.isNull(event.driver);
		Assert.isNull(event.reason);

		event = new StageVideoAvailabilityEvent("a", true, true, StageVideoAvailability.AVAILABLE);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals("available", event.availability);
		Assert.isTrue(StringTools.startsWith(event.toString(), "[Event type=\"a\" bubbles=true cancelable=true"));
	}

	public function test_VideoTextureEvent()
	{
		var event = new VideoTextureEvent(VideoTextureEvent.RENDER_STATE);
		Assert.equals("renderState", event.type);
		Assert.isNull(event.codecInfo);
		Assert.isNull(event.colorSpace);
		Assert.isNull(event.status);

		event = new VideoTextureEvent("a", true, true, "b", "c");
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals("b", event.status);
		Assert.equals("c", event.colorSpace);
	}

	// AIR's clones are plain events, which have lost what these have
	#if !flash
	public function test_clone()
	{
		var video = new VideoEvent("a", true, true, "b").clone();
		Assert.equals("a true true b", video.type + " " + video.bubbles + " " + video.cancelable + " " + video.status);
		var stageVideo = new StageVideoEvent("a", true, true, "b", "c").clone();
		Assert.equals("a true true b c", stageVideo.type + " " + stageVideo.bubbles + " " + stageVideo.cancelable + " " + stageVideo.status + " " + stageVideo.colorSpace);
		var availability = new StageVideoAvailabilityEvent("a", true, true, "b").clone();
		Assert.equals("a true true b", availability.type + " " + availability.bubbles + " " + availability.cancelable + " " + availability.availability);
		var texture = new VideoTextureEvent("a", true, true, "b", "c").clone();
		Assert.equals("a true true b c", texture.type + " " + texture.bubbles + " " + texture.cancelable + " " + texture.status + " " + texture.colorSpace);
	}
	#end

	public function test_constants()
	{
		Assert.equals("available", (StageVideoAvailability.AVAILABLE : String));
		Assert.equals("unavailable", (StageVideoAvailability.UNAVAILABLE : String));
		Assert.equals("driverTooOld", (StageVideoAvailabilityReason.DRIVER_TOO_OLD : String));
		Assert.equals("noError", (StageVideoAvailabilityReason.NO_ERROR : String));
		Assert.equals("unavailable", (StageVideoAvailabilityReason.UNAVAILABLE : String));
		Assert.equals("userDisabled", (StageVideoAvailabilityReason.USER_DISABLED : String));
		Assert.equals("wModeIncompatible", (StageVideoAvailabilityReason.WMODE_INCOMPATIBLE : String));
		Assert.equals("accelerated", (VideoStatus.ACCELERATED : String));
		Assert.equals("software", (VideoStatus.SOFTWARE : String));
		Assert.equals("unavailable", (VideoStatus.UNAVAILABLE : String));
	}
}
