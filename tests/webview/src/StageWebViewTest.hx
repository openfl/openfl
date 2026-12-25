package;

import haxe.Timer;
import openfl.Lib;
import openfl.display.BitmapData;
import openfl.display.FocusDirection;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.events.FocusEvent;
import openfl.events.LocationChangeEvent;
import openfl.geom.Rectangle;
import openfl.media.StageWebView;
import utest.Assert;
import utest.Async;
import utest.Test;
#if (sys || air)
import openfl.filesystem.File;
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
#end

/**
	Expected values are what Adobe AIR 32 gives, for a StageWebView that is not
	supported what it gives with the `tv` profile. All pages are made here.
**/
#if !flash
@:access(openfl.display.Stage)
@:access(openfl.media.StageWebView)
#end
class StageWebViewTest extends Test
{
	private static inline var RED = "<html><head><title>Red</title><style>html, body { margin: 0; background: #ff0000; }</style></head><body></body></html>";

	#if (sys || air)
	private var directory:File;
	#end
	private var events:Array<String>;
	private var keeper:StageWebView;
	private var pages:Array<String>;
	private var view:StageWebView;

	public function setupClass():Void
	{
		// WebView2 ends with its last view, and takes seconds to start again
		keeper = new StageWebView();
		keeper.loadString("");
	}

	public function teardownClass():Void
	{
		keeper.dispose();
	}

	public function setup():Void
	{
		events = [];
		pages = [];
		view = new StageWebView();
		listen(view, "");
	}

	public function teardown():Void
	{
		try
		{
			view.dispose();
		}
		catch (error:ArgumentError) {}

		#if (sys || air)
		if (directory != null) directory.deleteDirectory(true);
		directory = null;
		#end
	}

	public function test_new_():Void
	{
		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		Assert.equals("", view.title);
		Assert.equals("about:blank", view.location);
		Assert.isTrue(view.mediaPlaybackRequiresUserAction);
		Assert.isFalse(view.isHistoryBackEnabled);
		Assert.isFalse(view.isHistoryForwardEnabled);
		Assert.isNull(view.stage);
		Assert.isNull(view.viewPort);
	}

	public function test_notSupported():Void
	{
		if (StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		view.viewPort = new Rectangle(1, 2, 3, 4);
		view.viewPort = new Rectangle(0, 0, -5, 1);
		view.stage = Lib.current.stage;
		view.loadURL("about:blank");
		view.loadURL(null);
		view.loadString("text");
		view.loadString(null);
		view.reload();
		view.stop();
		view.historyBack();
		view.historyForward();
		view.assignFocus();

		for (i in 0...2)
		{
			Assert.isNull(view.title);
			Assert.isNull(view.location);
			Assert.isNull(view.stage);
			Assert.isNull(view.viewPort);
			Assert.isFalse(view.isHistoryBackEnabled);
			Assert.isFalse(view.isHistoryForwardEnabled);
			raisesInvalid(function() Assert.isTrue(view.mediaPlaybackRequiresUserAction));
			raisesInvalid(function() view.mediaPlaybackRequiresUserAction = true);
			raises(function() view.drawViewPortToBitmapData(null), TypeError, 2007, "Error #2007: Parameter bitmap must be non-null.");
			raisesInvalid(function() view.drawViewPortToBitmapData(new BitmapData(3, 4)));
			view.dispose();
		}

		Assert.same([], events);
	}

	public function test_viewPort():Void
	{
		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		var rect = new Rectangle(1, 2, 30, 40);
		view.viewPort = rect;
		viewPortIs(1, 2, 30, 40);

		// the property is a copy, both ways
		rect.x = 99;
		view.viewPort.y = 77;
		viewPortIs(1, 2, 30, 40);

		view.viewPort = null;
		Assert.isNull(view.viewPort);
	}

	public function test_viewPort_rounds():Void
	{
		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		view.viewPort = new Rectangle(1.5, 2.7, 10.4, 20.6);
		viewPortIs(2, 3, 10, 21);

		// a half goes to the even number
		view.viewPort = new Rectangle(2.5, 3.5, 2.5, 3.5);
		viewPortIs(2, 4, 2, 4);
		view.viewPort = new Rectangle(-1.5, -2.5, 1.49, 1.5);
		viewPortIs(-2, -2, 1, 2);
		view.viewPort = new Rectangle(0.49, -0.5, 1, 1);
		viewPortIs(0, 0, 1, 1);
	}

	public function test_viewPort_empty():Void
	{
		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		view.viewPort = new Rectangle(5, 6, 0, 0);
		viewPortIs(5, 6, 0, 0);
		view.viewPort = new Rectangle(0, 1, 0, 0);
		viewPortIs(0, 1, 0, 0);
		view.viewPort = new Rectangle(0, 0, 0, 7);
		viewPortIs(0, 0, 0, 7);
		view.viewPort = new Rectangle(0, 0, 7, 0);
		viewPortIs(0, 0, 7, 0);
		view.viewPort = new Rectangle(1, 0, 0, 0);
		viewPortIs(1, 0, 0, 0);

		view.viewPort = new Rectangle(0, 0, 0, 0);
		Assert.isNull(view.viewPort);
		view.viewPort = new Rectangle(1, 1, 1, 1);
		view.viewPort = new Rectangle(0.4, 0.5, 0.4, 0.5);
		Assert.isNull(view.viewPort);
	}

	public function test_viewPort_invalid():Void
	{
		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		view.viewPort = new Rectangle(1, 2, 3, 4);

		var rects = [
			new Rectangle(0, 0, -1, 10),
			new Rectangle(0, 0, 10, -1),
			new Rectangle(0, 0, -0.6, 10),
			new Rectangle(0, 0, 10, -0.6),
			new Rectangle(0, 0, -9000, 1),
			new Rectangle(0, 0, 1, -8193),
			new Rectangle(Math.NaN, 0, 1, 1),
			new Rectangle(0, Math.NaN, 1, 1),
			new Rectangle(0, 0, Math.NaN, 1),
			new Rectangle(0, 0, 1, Math.NaN),
			new Rectangle(Math.NEGATIVE_INFINITY, 0, 1, 1),
			new Rectangle(0, 0, 1, Math.POSITIVE_INFINITY),
			new Rectangle(Math.NaN, 9000, 1, 1),
			new Rectangle(9000, 0, 1, Math.NaN)
		];

		for (rect in rects)
		{
			raisesInvalid(function() view.viewPort = rect);
		}

		// rounded, this is not less than 0
		view.viewPort = new Rectangle(1, 2, -0.5, -0.4);
		viewPortIs(1, 2, 0, 0);
	}

	public function test_viewPort_outOfBounds():Void
	{
		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		view.viewPort = new Rectangle(8191, -8192, 8191, 8191);
		viewPortIs(8191, -8192, 8191, 8191);
		view.viewPort = new Rectangle(-8192, 8191, 8191.9, 1);
		viewPortIs(-8192, 8191, 8192, 1);

		var rects = [
			new Rectangle(8192, 0, 1, 1),
			new Rectangle(0, 8192, 1, 1),
			new Rectangle(0, 0, 8192, 1),
			new Rectangle(0, 0, 1, 8192),
			new Rectangle(-8192.5, 0, 1, 1),
			new Rectangle(0, -8193, 1, 1),
			new Rectangle(9000, 0, -5, 1),
			new Rectangle(0, 0, -5, 9000),
			new Rectangle(0, 0, 9000, -9000),
			new Rectangle(0, 1e20, 1, 1)
		];

		for (rect in rects)
		{
			raises(function() view.viewPort = rect, ArgumentError, 2006, "Error #2006: The supplied index is out of bounds.");
		}

		viewPortIs(-8192, 8191, 8192, 1);
	}

	public function test_nullArguments():Void
	{
		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		raises(function() view.loadURL(null), TypeError, 2007, "Error #2007: Parameter url must be non-null.");
		raises(function() view.loadString(null), TypeError, 2007, "Error #2007: Parameter text must be non-null.");
		raises(function() view.drawViewPortToBitmapData(null), TypeError, 2007, "Error #2007: Parameter bitmap must be non-null.");
		Assert.same([], events);
	}

	public function test_nothingLoaded():Void
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end

		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		view.reload();
		view.stop();
		view.historyBack();
		view.historyForward();
		view.assignFocus();

		Assert.equals("about:blank", view.location);
		Assert.isNull(view.stage);
		Assert.same([], events);
	}

	#if !(android || ios || linux || mac)
	public function test_mediaPlaybackRequiresUserAction():Void
	{
		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		view.mediaPlaybackRequiresUserAction = false;
		Assert.isTrue(view.mediaPlaybackRequiresUserAction);

		var other:StageWebView = Type.createInstance(StageWebView, [true, false]);
		Assert.isTrue(other.mediaPlaybackRequiresUserAction);
		other.dispose();
	}
	#end

	public function test_dispose():Void
	{
		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		view.dispose();

		var calls:Array<Void->Void> = [
			function() Assert.isNull(view.title),
			function() Assert.isNull(view.location),
			function() Assert.isNull(view.stage),
			function() Assert.isNull(view.viewPort),
			function() Assert.isTrue(view.mediaPlaybackRequiresUserAction),
			function() Assert.isFalse(view.isHistoryBackEnabled),
			function() Assert.isFalse(view.isHistoryForwardEnabled),
			function() view.stage = Lib.current.stage,
			function() view.viewPort = new Rectangle(0, 0, 3, 3),
			function() view.mediaPlaybackRequiresUserAction = true,
			function() view.loadURL("about:blank"),
			function() view.loadString("text"),
			function() view.reload(),
			function() view.stop(),
			function() view.historyBack(),
			function() view.historyForward(),
			function() view.assignFocus(),
			function() view.drawViewPortToBitmapData(new BitmapData(3, 3)),
			function() view.dispose()
		];

		for (call in calls)
		{
			raisesInvalid(call);
		}
	}

	public function test_drawViewPortToBitmapData_invalid():Void
	{
		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		raisesInvalid(function() view.drawViewPortToBitmapData(new BitmapData(5, 5)));

		view.viewPort = new Rectangle(0, 0, 30, 40);
		raisesInvalid(function() view.drawViewPortToBitmapData(new BitmapData(30, 41)));
		raisesInvalid(function() view.drawViewPortToBitmapData(new BitmapData(29, 40)));

		var bitmap = new BitmapData(30, 40);
		bitmap.dispose();
		raises(function() view.drawViewPortToBitmapData(bitmap), ArgumentError, 2015, "Error #2015: Invalid BitmapData.");

		// there is no page to draw
		bitmap = new BitmapData(30, 40, true, 0x80123456);
		view.drawViewPortToBitmapData(bitmap);
		Assert.equals(0x80123456, bitmap.getPixel32(0, 0));
	}

	@:timeout(20000)
	public function test_loadString(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		run(async, [
			function()
			{
				view.loadString("<html><head><title>First</title></head><body>first</body></html>");
				Assert.equals("about:blank", view.location);
				Assert.same([], events);
			},
			function()
			{
				Assert.same(["complete"], events);
				Assert.equals("about:blank", view.location);
				Assert.equals("First", view.title);
				view.loadString("<title>Second</title>", "text/plain");
			},
			function()
			{
				Assert.same(["complete", "complete"], events);
				Assert.equals("Second", view.title);
				view.reload();
			},
			function()
			{
				Assert.same(["complete", "complete", "complete"], events);
				Assert.equals("about:blank", view.location);
				Assert.equals("Second", view.title);
			}
		]);
	}

	#if !flash
	/**
		AIR keeps the title of the page before.
	**/
	@:timeout(20000)
	public function test_title_none(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		run(async, [
			function() view.loadString("<title>Title</title>"),
			function() view.loadString("<b>none</b>"),
			function() Assert.equals("", view.title)
		]);
	}
	#end

	@:timeout(20000)
	public function test_loadURL(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		var one = page("One");
		var two = page("Two");

		run(async, [
			function()
			{
				view.loadURL(one);
				Assert.equals(one, view.location);
				Assert.same(["locationChange " + one], events);
			},
			function()
			{
				Assert.same(["locationChange " + one, "complete"], events);
				Assert.equals(one, view.location);
				titleIs("One");
				Assert.isFalse(view.isHistoryBackEnabled);

				// the location stays the same
				events = [];
				view.loadURL(one);
			},
			function()
			{
				Assert.same(["complete"], events);

				events = [];
				view.loadURL(two);
			},
			function()
			{
				Assert.same(["locationChange " + two, "complete"], events);
				titleIs("Two");

				events = [];
				view.reload();
			},
			function()
			{
				Assert.same(["complete"], events);
				Assert.equals(two, view.location);

				events = [];
				view.loadString("<title>Text</title>");
				Assert.equals("about:blank", view.location);
				Assert.same(["locationChange about:blank"], events);
			},
			function()
			{
				Assert.same(["locationChange about:blank", "complete"], events);
				Assert.equals("Text", view.title);

				events = [];
				view.loadURL("about:blank");
			},
			function() Assert.same(["complete"], events)
		]);
	}

	@:timeout(20000)
	public function test_loadURL_beforeTheLastIsDone(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		var one = page("One");
		var two = page("Two");

		run(async, [
			function()
			{
				view.loadURL(one);
				view.loadURL(two);
			},
			function()
			{
				Assert.same(["locationChange " + one, "locationChange " + two, "complete"], events);
				Assert.equals(two, view.location);
				titleIs("Two");

				events = [];
				view.loadURL(one);
				view.loadString("<title>Text</title>");
			},
			function()
			{
				Assert.same(["locationChange " + one, "locationChange about:blank", "complete"], events);
				Assert.equals("Text", view.title);

				view.loadURL(one);
			},
			function()
			{
				events = [];
				view.reload();
				view.loadURL(two);
			},
			function()
			{
				Assert.same(["locationChange " + two, "complete"], events);
				titleIs("Two");
			}
		]);
	}

	@:timeout(20000)
	public function test_loadString_beforeTheLastIsDone(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		run(async, [
			function()
			{
				view.loadString("<title>First</title>");
				view.loadString("<title>Second</title>");
			},
			function()
			{
				Assert.same(["complete"], events);
				Assert.equals("Second", view.title);

				events = [];
				view.loadString("<title>First</title>");
				view.loadString("<title>Second</title>");
				view.loadString("<title>Third</title>");
			},
			function()
			{
				Assert.same(["complete"], events);
				Assert.equals("Third", view.title);
			}
		]);
	}

	@:timeout(20000)
	public function test_loadURL_script(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		run(async, [
			function() view.loadString("<title>Title</title>"),
			function()
			{
				view.loadURL("javascript:document.title = 'New title';void(0)");
				Assert.equals("about:blank", view.location);
				until(function() return view.title == "New title");
			},
			function()
			{
				// the script is taken as it is
				view.loadURL("javascript:document.title = 'a%20b%';void(0)");
				until(function() return view.title == "a%20b%");
			},
			function()
			{
				view.loadURL("javascript:throw 5");
				view.loadURL("javascript:document.title = 'c';void(0)");
				until(function() return view.title == "c");
			},
			function() Assert.same(["complete"], events)
		]);
	}

	@:timeout(20000)
	public function test_dispose_whileLoading(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		view.loadString("<title>Title</title>");
		view.dispose();

		Timer.delay(function()
		{
			Assert.same([], events);
			async.done();
		}, 500);
	}

	@:timeout(20000)
	public function test_dispose_inAListener(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		view.addEventListener(Event.COMPLETE, function(_)
		{
			view.dispose();
			raisesInvalid(function() Assert.isNull(view.location));
		});

		run(async, [
			function() view.loadString("<title>Title</title>"),
			function() Assert.same(["complete"], events)
		]);
	}

	#if !html5
	@:timeout(20000)
	public function test_loadURL_missing(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		var one = page("One");
		var missing = StringTools.replace(one, "One", "Missing");
		var error:ErrorEvent = null;
		view.addEventListener(ErrorEvent.ERROR, function(event) error = event);

		run(async, [
			function() view.loadURL(missing),
			function()
			{
				Assert.same(["locationChange " + missing, "error"], events);
				Assert.equals(missing, view.location);
				Assert.equals("Load error.", error.text);
				Assert.equals(3228, error.errorID);

				events = [];
				view.loadURL(one);
			},
			function()
			{
				Assert.same(["locationChange " + one, "complete"], events);
				titleIs("One");

				// what has no scheme belongs to the application, whose files cannot be shown this way
				events = [];
				view.loadURL("page.html");
				Assert.equals("app:/page.html", view.location);
			},
			function() Assert.same(["locationChange app:/page.html", "error"], events)
		]);
	}

	@:timeout(20000)
	public function test_loadURL_nativePath(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		var one = page("One");
		var path = directory.resolvePath("One.html").nativePath;

		run(async, [
			function()
			{
				view.loadURL(path);
				Assert.equals(one, view.location);
			},
			function()
			{
				Assert.same(["locationChange " + one, "complete"], events);
				titleIs("One");
			}
		]);
	}

	@:timeout(20000)
	public function test_history(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		var one = page("One");
		var two = page("Two");

		run(async, [
			function() view.loadURL(one),
			function() view.loadURL(two),
			function()
			{
				Assert.isTrue(view.isHistoryBackEnabled);
				Assert.isFalse(view.isHistoryForwardEnabled);

				events = [];
				view.historyForward();
				view.historyBack();
				Assert.equals(two, view.location);
			},
			function()
			{
				Assert.same(["locationChange " + one, "complete"], events);
				Assert.equals(one, view.location);
				titleIs("One");
				Assert.isFalse(view.isHistoryBackEnabled);
				Assert.isTrue(view.isHistoryForwardEnabled);

				events = [];
				view.historyBack();
				view.historyForward();
			},
			function()
			{
				Assert.same(["locationChange " + two, "complete"], events);
				titleIs("Two");
				Assert.isTrue(view.isHistoryBackEnabled);
				Assert.isFalse(view.isHistoryForwardEnabled);
			}
		]);
	}

	@:timeout(20000)
	public function test_locationChanging(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		var one = page("One");
		var two = page("Two");
		var last:LocationChangeEvent = null;
		view.addEventListener(LocationChangeEvent.LOCATION_CHANGING, function(event) last = event);

		run(async, [
			function() view.loadURL(one),
			function()
			{
				Assert.isNull(last);

				events = [];
				view.loadURL("javascript:document.location = 'Two.html'");
			},
			function()
			{
				Assert.same(["locationChanging " + two + " from " + one, "locationChange " + two, "complete"], events);
				titleIs("Two");
				Assert.isTrue(last.cancelable);
				Assert.isFalse(last.bubbles);

				// the page asks each time, after what the application did as well
				events = [];
				view.historyBack();
			},
			function()
			{
				Assert.same(["locationChange " + one, "complete"], events);

				events = [];
				view.addEventListener(LocationChangeEvent.LOCATION_CHANGING, preventDefault);
				view.loadURL("javascript:document.location = 'Two.html'");
				until(function() return events.length > 0);
			},
			function()
			{
				Assert.equals(one, view.location);

				// the application is not asked
				view.loadURL(two);
			},
			function() Assert.same(["locationChanging " + two + " from " + one, "locationChange " + two, "complete"], events)
		]);
	}

	@:timeout(20000)
	public function test_drawViewPortToBitmapData(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		var stage = Lib.current.stage;
		if (stage == null) return skip(async);

		view.stage = stage;
		view.viewPort = new Rectangle(10, 10, 80, 60);

		run(async, [
			function() view.loadString(RED),
			// give it time to draw
			function() Timer.delay(next, 500),
			function()
			{
				var bitmap = new BitmapData(80, 60, true, 0);
				view.drawViewPortToBitmapData(bitmap);
				Assert.equals(0xFFFF0000, bitmap.getPixel32(5, 5));

				#if !flash
				// AIR draws no more pixels than the stage is scaled to
				Assert.equals(0xFFFF0000, bitmap.getPixel32(78, 58));
				#end
			}
		]);
	}

	#if (!flash && lime >= "8.4.0")
	/**
		The view has more pixels than the view port on a stage that is scaled up.
	**/
	@:timeout(20000)
	public function test_drawViewPortToBitmapData_scaled(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		var stage = Lib.current.stage;
		if (stage == null) return skip(async);

		var matrix = stage.__displayMatrix;
		var scale = stage.window.scale;
		stage.__displayMatrix = new openfl.geom.Matrix(2 * scale, 0, 0, 2 * scale);
		view.stage = stage;
		view.viewPort = new Rectangle(10, 10, 40, 30);

		run(async, [
			function() view.loadString("<style>html { background: repeating-linear-gradient(90deg, #000 0 1px, #fff 1px 2px); }</style>"),
			function() Timer.delay(next, 500),
			function()
			{
				stage.__displayMatrix = matrix;
				Assert.equals(80, view.__webView.width);

				var bitmap = new BitmapData(40, 30, true, 0);
				view.drawViewPortToBitmapData(bitmap);

				// a black column and a white one in each pixel
				var red = (bitmap.getPixel32(20, 15) >> 16) & 0xFF;
				Assert.isTrue(red > 0x60 && red < 0xA0, "" + red);
			}
		]);
	}
	#end
	#end

	@:timeout(20000)
	public function test_stage(async:Async):Void
	{
		if (!StageWebView.isSupported) return skip(async);

		var stage = Lib.current.stage;
		if (stage == null) return skip(async);

		run(async, [
			function() view.loadString("<title>Title</title>"),
			function()
			{
				// the page stays while the view comes and goes
				view.viewPort = new Rectangle(10, 10, 80, 60);
				view.stage = stage;
				Assert.equals(stage, view.stage);
				view.stage = null;
				Assert.isNull(view.stage);
				view.stage = stage;
				Timer.delay(next, 300);
			},
			function()
			{
				Assert.same(["complete"], events);
				Assert.equals("Title", view.title);
			}
		]);
	}

	public function test_assignFocus():Void
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end

		if (!StageWebView.isSupported)
		{
			Assert.pass();
			return;
		}

		var stage = Lib.current.stage;
		if (stage == null)
		{
			Assert.pass();
			return;
		}

		var field = new openfl.text.TextField();
		field.type = INPUT;
		stage.addChild(field);
		var logStage = function(event:FocusEvent) events.push("stage " + event.type);
		stage.addEventListener(FocusEvent.FOCUS_IN, logStage);
		stage.addEventListener(FocusEvent.FOCUS_OUT, logStage);

		// it takes a stage and a view port, but no page
		view.stage = stage;
		view.assignFocus();
		view.stage = null;
		view.viewPort = new Rectangle(10, 10, 80, 60);
		view.assignFocus();
		Assert.same([], events);

		view.stage = stage;
		stage.focus = field;
		events = [];
		view.assignFocus();
		Assert.isNull(stage.focus);
		Assert.same(["stage focusOut", "focusIn"], events);

		// again, without losing it first
		events = [];
		view.assignFocus();
		Assert.same(["focusIn"], events);

		// the same stage again changes nothing
		events = [];
		view.stage = stage;
		stage.focus = field;
		Assert.same(["focusOut", "stage focusIn"], events);

		// one view takes it from another
		var other = new StageWebView();
		listen(other, "other ");
		other.stage = stage;
		other.viewPort = new Rectangle(100, 10, 80, 60);
		view.assignFocus();
		events = [];
		other.assignFocus();
		Assert.same(["focusOut", "other focusIn"], events);

		// and keeps it when the first one leaves
		events = [];
		view.stage = null;
		view.stage = stage;
		stage.focus = field;
		Assert.same(["other focusOut", "stage focusIn"], events);
		other.assignFocus();

		// a listener has the last word
		view.addEventListener(FocusEvent.FOCUS_IN, function(_) stage.focus = field);
		events = [];
		view.assignFocus();
		Assert.equals(field, stage.focus);
		Assert.same(["other focusOut", "focusIn", "focusOut", "stage focusIn"], events);
		other.assignFocus();

		// off the stage it says nothing
		events = [];
		other.stage = null;
		stage.focus = field;
		Assert.same(["stage focusIn"], events);
		events = [];
		view.assignFocus();
		Assert.same(["stage focusOut", "focusIn", "focusOut", "stage focusIn"], events);

		other.stage = stage;
		other.assignFocus();
		events = [];
		other.dispose();
		stage.focus = null;
		Assert.same([], events);

		stage.removeEventListener(FocusEvent.FOCUS_IN, logStage);
		stage.removeEventListener(FocusEvent.FOCUS_OUT, logStage);
		stage.removeChild(field);
	}

	#if (!flash && lime >= "8.4.0")
	/**
		These say what the web view says, and look at where it is.
	**/
	public function test_assignFocus_byTheUser():Void
	{
		var stage = Lib.current.stage;
		if (!StageWebView.isSupported || stage == null)
		{
			Assert.pass();
			return;
		}

		view.stage = stage;
		view.viewPort = new Rectangle(10, 10, 80, 60);
		view.loadString(RED);

		var frame = new Event(Event.ENTER_FRAME);
		var field = new openfl.text.TextField();
		field.type = INPUT;
		stage.addChild(field);
		stage.focus = field;

		view.__webView.onFocusIn.dispatch();
		Assert.isNull(stage.focus);
		Assert.same(["focusIn"], events);

		// the page has it already, or loses it for a moment only
		view.__webView.onFocusIn.dispatch();
		view.__webView.onFocusOut.dispatch();
		view.__webView.onFocusIn.dispatch();
		stage.dispatchEvent(frame);
		Assert.same(["focusIn"], events);

		view.__webView.onFocusOut.dispatch();
		stage.dispatchEvent(frame);
		stage.dispatchEvent(frame);
		Assert.same(["focusIn", "focusOut"], events);

		view.__webView.onFocusOut.dispatch();
		view.assignFocus();
		stage.dispatchEvent(frame);
		Assert.same(["focusIn", "focusOut", "focusIn"], events);

		// what a page off the stage does with it is its own affair
		events = [];
		view.stage = null;
		view.__webView.onFocusIn.dispatch();
		Assert.same([], events);

		stage.focus = null;
		stage.removeChild(field);
	}

	#if html5
	/**
		Elsewhere, only a window in front of the others can show it.
	**/
	@:timeout(20000)
	public function test_assignFocus_inThePage(async:Async):Void
	{
		var stage = Lib.current.stage;
		if (stage == null)
		{
			skip(async);
			return;
		}

		view.stage = stage;
		view.viewPort = new Rectangle(10, 10, 80, 60);

		run(async, [
			function() view.loadString("<input id='first'><input id='middle'><input id='last'>"),
			function()
			{
				view.assignFocus(FocusDirection.TOP);
				Assert.equals("first", focusedElement());
				view.assignFocus(FocusDirection.BOTTOM);
				Assert.equals("last", focusedElement());
				view.assignFocus();
				Assert.equals("last", focusedElement());

				js.Browser.document.activeElement.blur();
				Assert.isNull(focusedElement());
				view.assignFocus();
				Assert.notNull(focusedElement());

				// a listener has the last word
				var field = new openfl.text.TextField();
				field.type = INPUT;
				stage.addChild(field);
				stage.focus = field;
				js.Browser.document.activeElement.blur();
				view.addEventListener(FocusEvent.FOCUS_IN, function(_) stage.focus = field);
				view.assignFocus();
				Assert.isNull(focusedElement());
				stage.focus = null;
				stage.removeChild(field);
			}
		]);
	}

	private function focusedElement():String
	{
		var frame:js.html.IFrameElement = Std.downcast(js.Browser.document.activeElement, js.html.IFrameElement);
		return frame != null ? frame.contentDocument.activeElement.id : null;
	}
	#end

	public function test_viewPort_place():Void
	{
		var stage = Lib.current.stage;
		if (!StageWebView.isSupported || stage == null)
		{
			Assert.pass();
			return;
		}

		var frame = new Event(Event.ENTER_FRAME);
		var scale = stage.window.scale;

		var hadListeners = [stage.hasEventListener(Event.ENTER_FRAME), stage.hasEventListener(FocusEvent.FOCUS_IN)];

		view.viewPort = new Rectangle(20, 30, 80, 60);
		view.loadString(RED);
		Assert.isFalse(view.__webView.visible);
		Assert.equals(stage.window, view.__webView.window);

		view.stage = stage;
		placeIs(20 / scale, 30 / scale, 80 / scale, 60 / scale);

		view.viewPort = new Rectangle(-10, 40, 90, 70);
		placeIs(-10 / scale, 40 / scale, 90 / scale, 70 / scale);

		// one value at a time
		view.viewPort = new Rectangle(-10, 45, 90, 70);
		placeIs(-10 / scale, 45 / scale, 90 / scale, 70 / scale);
		view.viewPort = new Rectangle(-5, 45, 90, 70);
		placeIs(-5 / scale, 45 / scale, 90 / scale, 70 / scale);
		view.viewPort = new Rectangle(-5, 45, 95, 70);
		placeIs(-5 / scale, 45 / scale, 95 / scale, 70 / scale);
		view.viewPort = new Rectangle(-5, 45, 95, 75);
		placeIs(-5 / scale, 45 / scale, 95 / scale, 75 / scale);
		view.viewPort = new Rectangle(-10, 40, 90, 70);

		// it follows the stage
		var matrix = stage.__displayMatrix;
		stage.__displayMatrix = new openfl.geom.Matrix(2, 0, 0, 3, 5, 7);
		stage.dispatchEvent(frame);
		placeIs(-15 / scale, 127 / scale, 180 / scale, 210 / scale);
		stage.__displayMatrix = matrix;
		stage.dispatchEvent(frame);
		placeIs(-10 / scale, 40 / scale, 90 / scale, 70 / scale);

		for (rect in [null, new Rectangle(1, 1, 0, 0), new Rectangle(1, 1, 5, 0), new Rectangle(1, 1, 0, 5)])
		{
			view.viewPort = rect;
			Assert.isFalse(view.__webView.visible);
			view.viewPort = new Rectangle(1, 1, 5, 5);
			Assert.isTrue(view.__webView.visible);
		}

		view.stage = null;
		Assert.isFalse(view.__webView.visible);
		Assert.same(hadListeners, [stage.hasEventListener(Event.ENTER_FRAME), stage.hasEventListener(FocusEvent.FOCUS_IN)]);

		// nor does it follow the stage it was on
		view.viewPort = new Rectangle(3, 4, 50, 60);
		view.stage = stage;
		view.stage = null;
		stage.__displayMatrix = new openfl.geom.Matrix(2, 0, 0, 3, 5, 7);
		view.viewPort = new Rectangle(0, 0, 9, 9);
		stage.dispatchEvent(frame);
		stage.__displayMatrix = matrix;
		Assert.equals(Math.round(3 / scale), view.__webView.x);
	}

	private function placeIs(x:Float, y:Float, width:Float, height:Float):Void
	{
		var webView = view.__webView;
		Assert.isTrue(webView.visible);
		Assert.same([Math.round(x), Math.round(y), Math.round(x + width) - Math.round(x), Math.round(y + height) - Math.round(y)],
			[webView.x, webView.y, webView.width, webView.height]);
	}

	@:timeout(20000)
	public function test_errors_ofGivenUpLoads(async:Async):Void
	{
		if (!StageWebView.isSupported)
		{
			skip(async);
			return;
		}

		run(async, [
			function() view.loadString("<title>Title</title>"),
			function()
			{
				// none is on its way: this is what a connection that ended sounds like
				events = [];
				view.__webView.onError.dispatch("Navigation failed: 9");
			},
			function()
			{
				Assert.same(["error"], events);

				// a page that failed tries again by itself
				events = [];
				view.__webView.onNavigate.dispatch("about:blank");
				view.__webView.onError.dispatch("Navigation failed: 9");
				view.__webView.onError.dispatch("Navigation failed: 0");
				Assert.same([], events);
				view.__webView.onNavigate.dispatch("about:other");
				Assert.same(["locationChanging about:other from about:blank"], events);
				view.__webView.onLoad.dispatch();
			},
			function()
			{
				events = [];
				view.__webView.onNavigate.dispatch("about:blank");
				Assert.same(["locationChanging about:blank from about:blank"], events);

				view.loadString("<title>Third</title>");
				view.stop();
				view.stop();
				events = [];
				view.__webView.onError.dispatch("Navigation failed: 9");
				Assert.same([], events);
				view.__webView.onError.dispatch("Navigation failed: 9");
				Assert.same(["error"], events);

				// a page that is loaded again in another window is no news, whether it comes or not
				for (event in [view.__webView.onLoad.dispatch, view.__webView.onError.dispatch.bind("Navigation failed: 0")])
				{
					events = [];
					view.__hasFailed = false;
					view.__isRestoring = true;
					event();
					Assert.same([], events);
				}
			}
		]);
	}

	@:timeout(20000)
	public function test_onNavigate(async:Async):Void
	{
		if (!StageWebView.isSupported)
		{
			skip(async);
			return;
		}

		run(async, [
			function()
			{
				view.loadString("<title>Title</title>");

				// the page before the string can still go somewhere, but the string's own URL is not news
				view.__webView.onNavigate.dispatch("about:other");
				Assert.same(["locationChanging about:other from about:blank"], events);
				view.__webView.onNavigate.dispatch("data:text/html,a");
				view.__webView.onNavigate.dispatch("about:blank");
				Assert.equals(1, events.length);
			},
			function()
			{
				events = [];
				view.__webView.onNavigate.dispatch("data:text/html,a");
				view.__webView.onNavigate.dispatch("about:blank");
				Assert.same(["locationChanging data:text/html,a from about:blank", "locationChanging about:blank from about:blank"], events);

				// only what the application asked for, once
				events = [];
				view.__requests = ["about:a", "about:b", "about:c"];
				view.__webView.onNavigate.dispatch("about:d");
				Assert.same(["locationChanging about:d from about:blank"], events);
				view.__webView.onNavigate.dispatch("about:b");
				view.__webView.onNavigate.dispatch("about:c/");
				Assert.equals(1, events.length);
				view.__webView.onNavigate.dispatch("about:c");
				Assert.equals(2, events.length);

				// a page of the history can be any
				events = [];
				view.__requests = [null];
				view.__webView.onNavigate.dispatch("about:e");
				view.__requests = [null];
				view.__webView.onURLChange.dispatch("about:blank");
				Assert.same([], events);
				view.__webView.onNavigate.dispatch("about:e");
				Assert.equals(1, events.length);

				// while a page of a URL loads, one from data: is another
				events = [];
				view.__html = null;
				view.__isLoading = true;
				view.__webView.onNavigate.dispatch("data:text/html,a");
				Assert.equals(1, events.length);
			}
		]);
	}

	@:timeout(20000)
	public function test_onURLChange(async:Async):Void
	{
		if (!StageWebView.isSupported)
		{
			skip(async);
			return;
		}

		run(async, [
			function() view.loadString("<title>Title</title>"),
			function()
			{
				Assert.notNull(view.__html);
				events = [];
				view.__webView.onURLChange.dispatch("");
				view.__webView.onURLChange.dispatch("about:blank");
				Assert.same([], events);
				Assert.equals("about:blank", view.location);
				Assert.notNull(view.__html);

				// the page went on by itself: it is what a reload has to load
				view.__webView.onURLChange.dispatch("http://localhost");
				Assert.same(["locationChange http://localhost"], events);
				Assert.isNull(view.__html);

				view.__webView.onURLChange.dispatch("http://localhost/");
				Assert.equals(1, events.length);
				Assert.equals("http://localhost/", view.location);
			}
		]);
	}

	/**
		AIR does not load these.
	**/
	@:timeout(20000)
	public function test_loadURL_data(async:Async):Void
	{
		if (!StageWebView.isSupported)
		{
			skip(async);
			return;
		}

		// macOS takes no URL with characters that have to be encoded
		var url = "data:text/html,%3Ctitle%3EData%3C/title%3E";

		run(async, [
			function() view.loadURL(url),
			function()
			{
				Assert.same(["locationChange " + url, "complete"], events);
				Assert.equals(url, view.location);
			}
		]);
	}

	#if sys
	@:timeout(20000)
	public function test_stage_ofAnotherWindow(async:Async):Void
	{
		if (!StageWebView.isSupported || Lib.current.stage == null)
		{
			skip(async);
			return;
		}

		var options = new openfl.display.NativeWindowInitOptions();
		options.renderMode = "cpu";
		var window = new openfl.display.NativeWindow(options);
		var one = page("One");

		run(async, [
			function()
			{
				view.stage = Lib.current.stage;
				view.viewPort = new Rectangle(10, 10, 80, 60);
				view.loadURL(one);
			},
			function()
			{
				// the page is loaded again, and nothing says so
				view.stage = window.stage;
				Assert.equals(window.stage.window, view.__webView.window);
				Assert.isTrue(view.__webView.visible);
				Assert.equals(one, view.location);
				until(function() return view.title == "One" && !view.__isLoading);
			},
			function()
			{
				Assert.same(["locationChange " + one, "complete"], events);

				// a page that is still on its way says so
				events = [];
				view.loadString("<title>Text</title>");
				view.stage = Lib.current.stage;
				Assert.equals(Lib.current.stage.window, view.__webView.window);
			},
			function()
			{
				Assert.same(["locationChange about:blank", "complete"], events);
				Assert.equals("Text", view.title);

				view.stage = window.stage;
				window.close();
				Assert.isNull(view.__webView);
				Assert.equals("about:blank", view.location);
				Assert.equals("", view.title);

				// it can still be used
				events = [];
				view.stage = null;
				view.loadURL(one);
			},
			function() Assert.same(["locationChange " + one, "complete"], events)
		]);
	}
	#end
	#end

	// Helpers
	private var next:Void->Void;
	private var wait:(Void->Bool)->Void;

	private function listen(view:StageWebView, name:String):Void
	{
		var types:Array<String> = [Event.COMPLETE, ErrorEvent.ERROR, FocusEvent.FOCUS_IN, FocusEvent.FOCUS_OUT];

		for (type in types)
		{
			view.addEventListener(type, function(event:Event)
			{
				events.push(name + event.type);
				Assert.isFalse(event.bubbles);
				Assert.isFalse(event.cancelable);
			});
		}

		view.addEventListener(LocationChangeEvent.LOCATION_CHANGE, function(event)
		{
			events.push(name + event.type + " " + event.location);
			Assert.equals(event.location, view.location);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
		});
		view.addEventListener(LocationChangeEvent.LOCATION_CHANGING, function(event)
		{
			events.push(name + event.type + " " + event.location + " from " + view.location);
		});
	}

	/**
		Makes a page with a title, and returns its URL.
	**/
	private function page(title:String):String
	{
		var html = "<html><head><title>" + title + "</title></head><body>" + title + "</body></html>";

		#if html5
		if (js.Browser.location.protocol == "file:") return "data:text/html," + StringTools.urlEncode(html);

		var blob = new js.html.Blob([html], {type: "text/html"});
		return js.html.URL.createObjectURL(blob);
		#elseif (sys || air)
		if (directory == null)
		{
			directory = File.createTempDirectory();
			directory.createDirectory();
		}

		var file = directory.resolvePath(title + ".html");
		#if sys
		sys.io.File.saveContent(file.nativePath, html);
		#else
		var stream = new FileStream();
		stream.open(file, FileMode.WRITE);
		stream.writeUTFBytes(html);
		stream.close();
		#end
		return file.url;
		#else
		return null;
		#end
	}

	private function preventDefault(event:Event):Void
	{
		event.preventDefault();
	}

	private function raises(call:Void->Void, type:Dynamic, id:Int, message:String):Void
	{
		try
		{
			call();
			Assert.fail("nothing was thrown");
		}
		catch (error:openfl.errors.Error)
		{
			Assert.isOfType(error, type);
			Assert.equals(id, error.errorID);
			Assert.equals(message, error.message);
		}
	}

	private function raisesInvalid(call:Void->Void):Void
	{
		raises(call, ArgumentError, 2004, "Error #2004: One of the parameters is invalid.");
	}

	/**
		Runs steps one after another, the next one when a page has loaded or
		failed to, or when what the step gave to `until()` is true.
	**/
	private function run(async:Async, steps:Array<Void->Void>):Void
	{
		#if flash
		if (AirVersion.isAnother()) return async.done();
		#end

		var condition:Void->Bool = null;
		var isWaiting = false;

		next = function()
		{
			isWaiting = false;
			condition = null;
			var step = steps.shift();
			if (steps.length > 0) isWaiting = true;
			try
			{
				step();
			}
			catch (error:Dynamic)
			{
				// AIR would show it in a window, and wait
				Assert.fail("the step before the last " + steps.length + " threw " + error);
				isWaiting = false;
				steps = [];
			}

			if (steps.length == 0)
			{
				async.done();
			}
			else if (condition != null)
			{
				poll(condition);
			}
		};
		wait = function(value) condition = value;

		var onEnd = function(_:Event)
		{
			// after the other listeners, and out of the event
			if (isWaiting && condition == null) Timer.delay(next, 100);
			isWaiting = false;
		};
		view.addEventListener(Event.COMPLETE, onEnd);
		view.addEventListener(ErrorEvent.ERROR, onEnd);

		next();
	}

	private function titleIs(title:String):Void
	{
		#if html5
		// the page is of another site for a file, and keeps its title to itself
		if (js.Browser.location.protocol == "file:") title = "";
		#end
		Assert.equals(title, view.title);
	}

	private function until(condition:Void->Bool):Void
	{
		wait(condition);
	}

	private function poll(condition:Void->Bool):Void
	{
		if (condition())
		{
			next();
		}
		else
		{
			Timer.delay(function() poll(condition), 20);
		}
	}

	private function skip(async:Async):Void
	{
		Assert.pass();
		async.done();
	}

	private function viewPortIs(x:Float, y:Float, width:Float, height:Float):Void
	{
		Assert.isTrue(new Rectangle(x, y, width, height).equals(view.viewPort), "expected " + new Rectangle(x, y, width, height) + " but was " + view.viewPort);
	}
}
