package;

import openfl.display.ActionScriptVersion;
import openfl.display.BitmapData;
import openfl.display.Loader;
import openfl.display.LoaderInfo;
import openfl.display.PNGEncoderOptions;
import openfl.display.SWFVersion;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.SecurityError;
import openfl.events.Event;
import openfl.utils.ByteArray;
import openfl.Lib;
import utest.Assert;
import utest.Async;
import utest.Test;

class LoaderInfoTest extends Test
{
	@Ignored
	public function test_applicationDomain()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.applicationDomain;

		// Assert.isNull (exists);
	}

	public function test_bytes()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.bytes;

		Assert.isNull(exists);
	}

	public function test_bytesLoaded()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.bytesLoaded;

		Assert.notNull(exists);
	}

	public function test_bytesTotal()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.bytesTotal;

		Assert.notNull(exists);
	}

	public function test_content()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.content;

		Assert.isNull(exists);
	}

	public function test_contentType()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.contentType;

		Assert.isNull(exists);
	}

	@Ignored
	public function test_frameRate()
	{
		#if !flash // throws error until certain types of content are loaded

		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.frameRate;

		// Assert.notNull (exists);
		#end
	}

	@Ignored
	public function test_height()
	{
		#if !flash // throws error until certain types of content are loaded

		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.height;

		// Assert.notNull (exists);
		#end
	}

	public function test_loader()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.loader;

		Assert.notNull(exists);
	}

	@Ignored
	public function test_loaderURL()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.loaderURL;

		// Assert.notNull (exists);
	}

	@Ignored
	public function test_parameters()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.parameters;

		// Assert.notNull (exists);
	}

	@Ignored
	public function test_parentAllowsChild()
	{
		#if !flash // throws error until certain types of content are loaded

		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.parentAllowsChild;

		// Assert.notNull (exists);
		#end
	}

	@Ignored
	public function test_sameDomain()
	{
		#if !flash // throws error until certain types of content are loaded

		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.sameDomain;

		// Assert.notNull (exists);
		#end
	}

	@Ignored
	public function test_sharedEvents()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.sharedEvents;

		// Assert.notNull (exists);
	}

	// The expected values from here to test_url are what AIR 32 gives

	private static inline var NOT_LOADED = "Error #2099: The loading object is not sufficiently loaded to provide this information.";
	private static inline var NOT_SWF = "Error #2098: The loading object is not a .swf file, you cannot request SWF properties from it.";

	// Older versions of Haxe leave out the reading of a property whose value nobody takes
	private static function read(value:Dynamic):Void {}

	private static function assertError(type:Class<Dynamic>, id:Int, message:String, f:Void->Void, ?pos:haxe.PosInfos):Void
	{
		try
		{
			f();
		}
		catch (error:Error)
		{
			Assert.isOfType(error, type, pos);
			Assert.equals(id, error.errorID, pos);
			if (message != null) Assert.equals(message, error.message, pos);
			return;
		}

		Assert.fail("no error #" + id, pos);
	}

	private static function image():ByteArray
	{
		var bitmapData = new BitmapData(4, 3, false, 0xFF0000);
		return bitmapData.encode(bitmapData.rect, new PNGEncoderOptions());
	}

	public function test_versions()
	{
		Assert.equals(2, (cast ActionScriptVersion.ACTIONSCRIPT2 : Int));
		Assert.equals(3, (cast ActionScriptVersion.ACTIONSCRIPT3 : Int));

		var versions:Array<UInt> = [
			SWFVersion.FLASH1, SWFVersion.FLASH2, SWFVersion.FLASH3, SWFVersion.FLASH4, SWFVersion.FLASH5, SWFVersion.FLASH6, SWFVersion.FLASH7,
			SWFVersion.FLASH8, SWFVersion.FLASH9, SWFVersion.FLASH10, SWFVersion.FLASH11, SWFVersion.FLASH12
		];
		for (i in 0...versions.length)
		{
			Assert.equals(i + 1, Std.int(versions[i]));
		}
	}

	public function test_empty()
	{
		var info = new Loader().contentLoaderInfo;
		assertError(Error, 2099, NOT_LOADED, function() read(info.swfVersion));
		assertError(Error, 2099, NOT_LOADED, function() read(info.actionScriptVersion));
		Assert.isTrue(info.isURLInaccessible);
		Assert.isNull(info.childSandboxBridge);
		Assert.isNull(info.parentSandboxBridge);

		// the content that would expose something is not there yet
		assertError(SecurityError, 3206, null, function() info.childSandboxBridge = {});
		Assert.isNull(info.childSandboxBridge);

		var bridge = {};
		info.parentSandboxBridge = bridge;
		Assert.equals(bridge, info.parentSandboxBridge);
	}

	@:timeout(5000)
	public function test_image(async:Async)
	{
		var loader = new Loader();
		var info = loader.contentLoaderInfo;
		info.addEventListener(Event.COMPLETE, function(_)
		{
			assertError(Error, 2098, NOT_SWF, function() read(info.swfVersion));
			assertError(Error, 2098, NOT_SWF, function() read(info.actionScriptVersion));
			Assert.isFalse(info.isURLInaccessible);
			Assert.equals(4, info.width);
			Assert.equals(3, info.height);

			var child = {};
			var parent = {};
			info.childSandboxBridge = child;
			info.parentSandboxBridge = parent;
			Assert.equals(child, info.childSandboxBridge);
			Assert.equals(parent, info.parentSandboxBridge);

			// what the content exposed goes with it
			loader.unload();
			Assert.isNull(info.childSandboxBridge);
			Assert.equals(parent, info.parentSandboxBridge);
			Assert.isTrue(info.isURLInaccessible);
			assertError(Error, 2099, NOT_LOADED, function() read(info.swfVersion));
			assertError(Error, 2099, NOT_LOADED, function() read(info.actionScriptVersion));
			async.done();
		});
		loader.loadBytes(image());
	}

	public function test_main()
	{
		#if flash
		var info = Lib.current.loaderInfo;
		#else
		if (Lib.current.loaderInfo == null) @:privateAccess Lib.current.__loaderInfo = LoaderInfo.create(null);
		var info = @:privateAccess Lib.current.__loaderInfo;
		// AIR 32's own SWF version. On AIR it is the version that the tests are compiled for.
		Assert.isTrue(info.swfVersion == 43);
		Assert.equals(3, (info.actionScriptVersion : Int));
		#end
		Assert.isFalse(info.isURLInaccessible);
		Assert.isNull(info.childSandboxBridge);
		Assert.isNull(info.parentSandboxBridge);
		var message = "Error #3206: Caller " + info.url + " cannot set LoaderInfo property ";
		assertError(SecurityError, 3206, message + "childSandboxBridge.", function() info.childSandboxBridge = {});
		assertError(SecurityError, 3206, message + "parentSandboxBridge.", function() info.parentSandboxBridge = {});
		Assert.isNull(info.childSandboxBridge);
		Assert.isNull(info.parentSandboxBridge);
	}

	public function test_getLoaderInfoByDefinition()
	{
		var message = "Error #1508: The value specified for argument object is invalid.";
		for (value in ([null, 5, 1.5, true, false, "", "Sprite"] : Array<Dynamic>))
		{
			assertError(ArgumentError, 1508, message, function() LoaderInfo.getLoaderInfoByDefinition(value));
		}

		#if !flash
		// In AIR's application sandbox it is a SecurityError for every object
		if (Lib.current.loaderInfo == null) @:privateAccess Lib.current.__loaderInfo = LoaderInfo.create(null);
		var main = @:privateAccess Lib.current.__loaderInfo;
		for (value in ([this, LoaderInfoTest, Loader, {}, [], image] : Array<Dynamic>))
		{
			Assert.equals(main, LoaderInfo.getLoaderInfoByDefinition(value));
		}
		#end
	}

	public function test_url()
	{
		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.url;

		Assert.isNull(exists);
	}

	@Ignored
	public function test_width()
	{
		#if !flash // throws error until certain types of content are loaded

		// TODO: Confirm functionality

		var loader = new Loader();
		var exists = loader.contentLoaderInfo.width;

		// Assert.notNull (exists);
		#end
	}

	#if !flash
	@:access(openfl.display.LoaderInfo)
	public function test_completeOfTheMainLoaderInfo()
	{
		var events:Array<String> = [];
		var info = LoaderInfo.create(null);
		var preloader = function(event:Event) events.push("preloader " + event.type);
		info.addEventListener(Event.COMPLETE, preloader);

		// the assets are loaded
		info.__complete();
		Assert.equals("preloader complete", events.join(","));

		// the main class was created
		events = [];
		info.addEventListener(Event.INIT, function(event:Event) events.push("main " + event.type));
		info.addEventListener(Event.COMPLETE, function(event:Event) events.push("main " + event.type));
		info.__start();
		Assert.equals("main init,main complete", events.join(","));

		// the listener of the preloader is still there
		Assert.isTrue(info.hasEventListener(Event.COMPLETE));
		events = [];
		info.dispatchEvent(new Event(Event.COMPLETE));
		Assert.isTrue(events.indexOf("preloader complete") != -1);
		info.removeEventListener(Event.COMPLETE, preloader);
		events = [];
		info.dispatchEvent(new Event(Event.COMPLETE));
		Assert.equals("main complete", events.join(","));
	}
	#end
}
