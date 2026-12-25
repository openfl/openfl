package;

import openfl.Lib;
import openfl.display.Sprite;
import openfl.errors.IllegalOperationError;
import openfl.events.Event;
import openfl.geom.Point;
import openfl.geom.Rectangle;
#if (!flash || air)
import openfl.html.HTMLHost;
import openfl.html.HTMLLoader;
import openfl.html.HTMLPDFCapability;
import openfl.html.HTMLSWFCapability;
#end
import openfl.net.URLRequest;
import openfl.system.ApplicationDomain;
#if (sys || air)
import openfl.display.NativeWindowInitOptions;
#end
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives where HTMLLoader is not
	supported, as with its `mobileDevice` profile.
**/
class HTMLLoaderTest extends Test
{
	#if (!flash || air)
	public function test_constants()
	{
		Assert.equals("htmlBoundsChange", Event.HTML_BOUNDS_CHANGE);
		Assert.equals("htmlDOMInitialize", Event.HTML_DOM_INITIALIZE);
		Assert.equals("htmlRender", Event.HTML_RENDER);
		Assert.equals("locationChange", Event.LOCATION_CHANGE);

		Assert.equals(0, HTMLPDFCapability.STATUS_OK);
		Assert.equals(3201, HTMLPDFCapability.ERROR_INSTALLED_READER_NOT_FOUND);
		Assert.equals(3202, HTMLPDFCapability.ERROR_INSTALLED_READER_TOO_OLD);
		Assert.equals(3203, HTMLPDFCapability.ERROR_PREFERRED_READER_TOO_OLD);
		Assert.equals(3204, HTMLPDFCapability.ERROR_CANNOT_LOAD_READER);

		Assert.equals(0, HTMLSWFCapability.STATUS_OK);
		Assert.equals(3221, HTMLSWFCapability.ERROR_INSTALLED_PLAYER_NOT_FOUND);
		Assert.equals(3222, HTMLSWFCapability.ERROR_INSTALLED_PLAYER_TOO_OLD);
	}

	public function test_capability()
	{
		#if !flash
		Assert.isFalse(HTMLLoader.isSupported);
		#end

		if (HTMLLoader.isSupported)
		{
			Assert.pass();
			return;
		}

		Assert.equals(3201, HTMLLoader.pdfCapability);
		Assert.equals(3221, HTMLLoader.swfCapability);
	}

	public function test_properties()
	{
		if (HTMLLoader.isSupported)
		{
			Assert.pass();
			return;
		}

		var loader = new HTMLLoader();
		checkProperties(loader);

		loader.authenticate = true;
		loader.cacheResponse = true;
		loader.height = 50;
		loader.historyPosition = 3;
		loader.htmlHost = new HTMLHost();
		loader.idleTimeout = 5;
		loader.manageCookies = true;
		loader.navigateInSystemBrowser = true;
		loader.paintsDefaultBackground = true;
		loader.placeLoadStringContentInApplicationSandbox = true;
		loader.runtimeApplicationDomain = ApplicationDomain.currentDomain;
		loader.scrollH = 5;
		loader.scrollV = 6;
		loader.textEncodingFallback = "utf-8";
		loader.textEncodingOverride = "utf-8";
		loader.useCache = true;
		loader.userAgent = "agent";
		loader.width = 40;
		checkProperties(loader);
	}

	public function test_size()
	{
		if (HTMLLoader.isSupported)
		{
			Assert.pass();
			return;
		}

		// what is drawn in it has bounds, but gives it no size, and a size does not scale it
		var loader = new HTMLLoader();
		loader.graphics.beginFill(0);
		loader.graphics.drawRect(0, 0, 10, 20);
		loader.width = 40;
		loader.height = 60;

		Assert.equals(0, loader.width);
		Assert.equals(0, loader.height);
		Assert.equals(1, loader.scaleX);
		Assert.equals(1, loader.scaleY);
		Assert.isTrue(new Rectangle(0, 0, 10, 20).equals(loader.getBounds(loader)));
	}

	public function test_load()
	{
		if (HTMLLoader.isSupported)
		{
			Assert.pass();
			return;
		}

		var loader = new HTMLLoader();
		var events = [];
		for (type in ["complete", "htmlDOMInitialize", "htmlRender", "htmlBoundsChange", "locationChange", "locationChanging", "scroll", "ioError"])
		{
			loader.addEventListener(type, function(event:Event) events.push(event.type));
		}

		loader.load(new URLRequest("about:blank"));
		checkProperties(loader);
		loader.load(null);
		loader.loadString("text");
		checkProperties(loader);
		loader.loadString(null);
		loader.reload();
		loader.cancelLoad();
		loader.historyBack();
		loader.historyForward();
		loader.historyGo(1);

		checkProperties(loader);
		Assert.isNull(loader.getHistoryAt(0));
		Assert.same([], events);
	}

	#if (sys || air)
	public function test_createRootWindow()
	{
		if (HTMLLoader.isSupported)
		{
			Assert.pass();
			return;
		}

		Assert.isNull(HTMLLoader.createRootWindow());
		Assert.isNull(HTMLLoader.createRootWindow(true, new NativeWindowInitOptions(), false, new Rectangle(0, 0, 100, 100)));
	}
	#end

	public function test_children()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		var loader = new HTMLLoader();
		var child = new Sprite();
		Lib.current.addChild(loader);

		var calls:Array<Void->Void> = [
			function() loader.addChild(child),
			function() loader.addChild(null),
			function() loader.addChildAt(child, 0),
			function() loader.areInaccessibleObjectsUnderPoint(new Point(1, 1)),
			function() loader.getChildAt(0),
			function() loader.getChildByName("name"),
			function() loader.getChildIndex(child),
			function() loader.getObjectsUnderPoint(new Point(1, 1)),
			function() loader.removeChild(child),
			function() loader.removeChildAt(0),
			function() loader.setChildIndex(child, 0),
			function() loader.swapChildren(child, child),
			function() loader.swapChildrenAt(0, 1)
		];

		for (call in calls)
		{
			try
			{
				call();
				Assert.fail("nothing was thrown");
			}
			catch (error:IllegalOperationError)
			{
				Assert.equals(2037, error.errorID);
				Assert.equals("Error #2037: Functions called in incorrect sequence, or earlier call was unsuccessful.", error.message);
			}
		}

		loader.removeChildren();
		Assert.isNull(child.parent);
		Assert.isFalse(loader.contains(child));
		Assert.isFalse(loader.contains(loader));
		Assert.isFalse(loader.contains(null));
		Lib.current.removeChild(loader);
	}

	private function checkProperties(loader:HTMLLoader):Void
	{
		Assert.isFalse(loader.authenticate);
		Assert.isFalse(loader.cacheResponse);
		Assert.equals(0, loader.contentHeight);
		Assert.equals(0, loader.contentWidth);
		Assert.isFalse(loader.hasFocusableContent);
		Assert.equals(0, loader.height);
		Assert.equals(0, loader.historyLength);
		Assert.equals(0, loader.historyPosition);
		Assert.isNull(loader.htmlHost);
		Assert.equals(0, loader.idleTimeout);
		Assert.isFalse(loader.loaded);
		Assert.isNull(loader.location);
		Assert.isFalse(loader.manageCookies);
		Assert.isFalse(loader.navigateInSystemBrowser);
		Assert.equals(0, loader.numChildren);
		Assert.isFalse(loader.paintsDefaultBackground);
		Assert.isFalse(loader.placeLoadStringContentInApplicationSandbox);
		Assert.isNull(loader.runtimeApplicationDomain);
		Assert.equals(0, loader.scrollH);
		Assert.equals(0, loader.scrollV);
		Assert.isNull(loader.textEncodingFallback);
		Assert.isNull(loader.textEncodingOverride);
		Assert.isFalse(loader.useCache);
		Assert.isNull(loader.userAgent);
		Assert.equals(0, loader.width);
		Assert.isNull(loader.window);
	}
	#end
}
