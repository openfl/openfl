package;

import openfl.events.AudioOutputChangeEvent;
import openfl.events.ShaderEvent;
import openfl.sensors.Geolocation;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.events.MediaEvent;
import openfl.media.CameraRoll;
import openfl.media.CameraRollBrowseOptions;
import openfl.media.CameraUI;
import openfl.media.MediaPromise;
import openfl.net.InterfaceAddress;
import openfl.net.NetworkInfo;
import openfl.net.NetworkInterface;
#end

/**
	Classes that Flash lets a program extend, though few programs do. That this
	compiles is most of the test, and Adobe AIR 32 checks its own when they load.
**/
class ExtendedClassesTest extends Test
{
	public function test_events()
	{
		var audio = new OwnAudioOutputChangeEvent();
		Assert.equals("own", audio.type);
		Assert.isTrue((audio is AudioOutputChangeEvent));
		var shader = new OwnShaderEvent();
		Assert.equals("own", shader.type);
		Assert.isTrue((shader is ShaderEvent));
		#if !flash
		var media = new OwnMediaEvent();
		Assert.equals("own", media.type);
		Assert.isTrue((media is MediaEvent));
		#end
	}

	public function test_others()
	{
		Assert.notNull(Type.getClassName(OwnGeolocation));
		#if !flash
		var types:Array<Class<Dynamic>> = [
			OwnCameraRoll,
			OwnCameraRollBrowseOptions,
			OwnCameraUI,
			OwnInterfaceAddress,
			OwnMediaPromise,
			OwnNetworkInfo,
			OwnNetworkInterface
		];
		for (type in types)
		{
			Assert.notNull(Type.getSuperClass(type));
		}
		#end
	}
}

private class OwnAudioOutputChangeEvent extends AudioOutputChangeEvent
{
	public function new()
	{
		super("own");
	}
}

private class OwnShaderEvent extends ShaderEvent
{
	public function new()
	{
		super("own");
	}
}

private class OwnGeolocation extends Geolocation {}

#if !flash
private class OwnMediaEvent extends MediaEvent
{
	public function new()
	{
		super("own");
	}
}

private class OwnCameraRoll extends CameraRoll {}
private class OwnCameraRollBrowseOptions extends CameraRollBrowseOptions {}
private class OwnCameraUI extends CameraUI {}
private class OwnInterfaceAddress extends InterfaceAddress {}
private class OwnMediaPromise extends MediaPromise {}
private class OwnNetworkInfo extends NetworkInfo {}
private class OwnNetworkInterface extends NetworkInterface {}
#end
