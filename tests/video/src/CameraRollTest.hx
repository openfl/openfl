package;

import openfl.display.BitmapData;
import openfl.errors.Error;
import openfl.events.MediaEvent;
import openfl.media.CameraRoll;
import openfl.media.CameraRollBrowseOptions;
import openfl.media.CameraUI;
import openfl.media.MediaType;
import openfl.permissions.PermissionStatus;
import utest.Assert;
import utest.Test;

/**
	What a desktop has none of: the pictures and the camera application of a
	phone. The expected values were read from Adobe AIR 32 on Windows.
**/
class CameraRollTest extends Test
{
	private function errorOf(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (e:Dynamic)
		{
			return cast(e, Error).errorID;
		}
		return 0;
	}

	public function test_cameraRoll()
	{
		Assert.isFalse(CameraRoll.supportsAddBitmapData);
		Assert.isFalse(CameraRoll.supportsBrowseForImage);
		Assert.equals("denied", (CameraRoll.permissionStatus : String));

		var roll = new CameraRoll();
		var events = 0;
		for (type in ["cancel", "complete", "error", "permissionStatus", "select"])
		{
			roll.addEventListener(type, function(_) events++);
		}
		Assert.equals(2007, errorOf(function() roll.addBitmapData(null)));
		roll.addBitmapData(new BitmapData(2, 2));
		roll.browseForImage();
		roll.browseForImage(new CameraRollBrowseOptions());
		roll.requestPermission();
		Assert.equals(0, events);
	}

	public function test_cameraRollBrowseOptions()
	{
		var options = new CameraRollBrowseOptions();
		Assert.equals(0, options.width);
		Assert.equals(0, options.height);
		Assert.equals(0, options.origin.x);
		Assert.equals(0, options.origin.y);
		Assert.isTrue(options.origin.isEmpty());
	}

	public function test_cameraUI()
	{
		Assert.isFalse(CameraUI.isSupported);
		Assert.equals("denied", (CameraUI.permissionStatus : String));

		var ui = new CameraUI();
		var events = 0;
		for (type in ["cancel", "complete", "error", "permissionStatus"])
		{
			ui.addEventListener(type, function(_) events++);
		}
		ui.launch(cast MediaType.IMAGE);
		ui.launch(cast MediaType.VIDEO);
		ui.requestPermission();
		Assert.equals(2004, errorOf(function() ui.launch(cast null)));
		Assert.equals(0, events);
	}

	// Lime's class for AIR does not turn into a String by itself
	private function stringOf(value:MediaType):String
	{
		return #if flash cast #end value;
	}

	public function test_mediaType()
	{
		Assert.equals("image", stringOf(MediaType.IMAGE));
		Assert.equals("video", stringOf(MediaType.VIDEO));
	}

	public function test_mediaEvent()
	{
		Assert.equals("complete", (MediaEvent.COMPLETE : String));
		Assert.equals("select", (MediaEvent.SELECT : String));

		var event = new MediaEvent(MediaEvent.SELECT);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.data);
		Assert.equals('[MediaEvent type="select" bubbles=false cancelable=false data=null]', event.toString());

		var clone:MediaEvent = cast new MediaEvent(MediaEvent.COMPLETE, true, true).clone();
		Assert.equals("complete", clone.type);
		Assert.isTrue(clone.bubbles);
		Assert.isTrue(clone.cancelable);
		Assert.isNull(clone.data);
	}
}
