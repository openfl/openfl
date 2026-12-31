package;

import haxe.Timer;
import openfl.display.BitmapData;
import openfl.display.Loader;
import openfl.display.PNGEncoderOptions;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.events.SecurityErrorEvent;
import openfl.system.LoaderContext;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.utils.IDataInput;
import openfl.net.ObjectEncoding;
import utest.Assert;
import utest.Async;
import utest.Test;
#if (!flash || (air && haxe_ver >= 4.3))
import openfl.desktop.IFilePromise;

/**
	`Loader.loadFilePromise()`. The expected values are what Adobe AIR 32 gives, but for the asynchronous promises: AIR on
	Windows throws a null reference error for each, so these follow the reference of IFilePromise.
**/
class LoaderFilePromiseTest extends Test
{
	private static function image(width:Int = 4, height:Int = 3):ByteArray
	{
		var bitmapData = new BitmapData(width, height, false, 0xFF0000);
		var bytes = bitmapData.encode(bitmapData.rect, new PNGEncoderOptions());
		bytes.position = 0;
		return bytes;
	}

	private static function errorOf(f:Void->Void):String
	{
		try
		{
			f();
		}
		catch (error:Error)
		{
			return error.errorID + " " + error.message;
		}
		return "none";
	}

	private static function eventsOf(loader:Loader):Array<String>
	{
		var log:Array<String> = [];
		var info = loader.contentLoaderInfo;
		info.addEventListener(Event.OPEN, function(_) log.push("open"));
		info.addEventListener(ProgressEvent.PROGRESS, function(event:ProgressEvent) log.push(event.bytesLoaded + "/" + event.bytesTotal));
		info.addEventListener(Event.UNLOAD, function(_) log.push("unload"));
		info.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent) log.push("ioError " + event.errorID));
		info.addEventListener(SecurityErrorEvent.SECURITY_ERROR, function(event:SecurityErrorEvent) log.push("securityError " + event.errorID));
		info.addEventListener(Event.COMPLETE, function(_) log.push("complete " + loader.numChildren));
		return log;
	}

	#if air
	// These have to compile. The camera roll gives the first, which cannot be made here, and the second is in a
	// library of AIR's that a program adds, so neither is called
	private static function loadMediaPromise(promise:flash.media.MediaPromise):Void
	{
		if (!promise.isAsync) new Loader().loadFilePromise(promise);
	}

	private static function loadURLFilePromise(url:String):Void
	{
		var promise = new air.desktop.URLFilePromise();
		promise.request = new flash.net.URLRequest(url);
		promise.relativePath = "image.png";
		new Loader().loadFilePromise(promise);
	}
	#end

	@:timeout(10000)
	public function test_loadFilePromise(async:Async):Void
	{
		var bytes = image();
		var size:Int = bytes.length;
		var loader = new Loader();
		var info = loader.contentLoaderInfo;
		var log = eventsOf(loader);
		var promise = new Promised(bytes);
		var step = 0;
		info.addEventListener(Event.COMPLETE, function(_)
		{
			step++;
			Assert.equals(1, loader.numChildren);
			if (step == 1)
			{
				Assert.equals(4, info.width);
				Assert.equals(3, info.height);
				Assert.equals('open,0open,$size/0,$size/$size,complete 1', log.join(","));
				Assert.equals("", promise.calls.join(","));

				// a second one, from inside of the data
				log.splice(0, log.length);
				var more = new ByteArray();
				more.writeInt(0);
				more.writeBytes(image(6, 5));
				more.position = 4;
				size = more.length - 4;
				promise = new Promised(more);
				promise.onOpen = function() log.push(loader.numChildren + "open");
				loader.loadFilePromise(promise);
				Assert.equals('unload,open,0open,$size/0,$size/$size', log.slice(0, 5).join(","));
			}
			else
			{
				Assert.equals(6, info.width);
				Assert.equals(5, info.height);
				Assert.equals('unload,open,0open,$size/0,$size/$size,complete 1', log.join(","));
				async.done();
			}
		});
		// all of the data is read during the call, and Neko and C++ even make the picture in it
		promise.onOpen = function() log.push(loader.numChildren + "open");
		loader.loadFilePromise(promise);
		if (step == 0) Assert.equals('open,0open,$size/0,$size/$size', log.join(","));
	}

	public function test_errors():Void
	{
		var loader = new Loader();
		var log = eventsOf(loader);
		var none = "2007 Error #2007: Parameter promise must be non-null.";
		var parent = "2194 Error #2194: Parameter LoaderContext.requestedContentParent cannot be a Loader.";
		var parameters = "2196 Error #2196: Parameter LoaderContext.parameters must be an Object with only String values.";
		var badParent = new LoaderContext();
		badParent.requestedContentParent = new Loader();
		var badParameters = new LoaderContext();
		badParameters.parameters = {a: 5};
		var both = new LoaderContext();
		both.requestedContentParent = new Loader();
		both.parameters = {a: 5};
		var promise = new Promised(image());
		Assert.equals(none, errorOf(function() loader.loadFilePromise(null)));
		Assert.equals(none, errorOf(function() loader.loadFilePromise(null, both)));
		Assert.equals(parent, errorOf(function() loader.loadFilePromise(promise, badParent)));
		Assert.equals(parameters, errorOf(function() loader.loadFilePromise(promise, badParameters)));
		Assert.equals(parameters, errorOf(function() loader.loadFilePromise(promise, both)));
		Assert.equals("", log.join(","));

		// a promise without data is an event, and what its own code throws goes on
		loader.loadFilePromise(new Promised(null));
		Assert.equals("open,ioError 2032", log.join(","));
		promise.onOpen = function() throw new Error("mine", 5);
		Assert.equals("5 mine", errorOf(function() loader.loadFilePromise(promise)));
	}

	@:timeout(10000)
	public function test_context(async:Async):Void
	{
		var parent = new Sprite();
		var context = new LoaderContext();
		context.requestedContentParent = parent;
		context.parameters = {a: "1"};
		var loader = new Loader();
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(_)
		{
			Assert.equals(parent, loader.content.parent);
			Assert.equals("1", Reflect.field(loader.contentLoaderInfo.parameters, "a"));
			async.done();
		});
		loader.loadFilePromise(new Promised(image()), context);
	}

	#if !flash
	@:timeout(10000)
	public function test_noPicture(async:Async):Void
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes("this is no picture");
		bytes.position = 0;
		var loader = new Loader();
		var other = new Loader();
		var ends:Array<String> = [];
		// It ends as loadBytes() does, which is no error in a browser
		for (info in [loader.contentLoaderInfo, other.contentLoaderInfo])
		{
			for (type in ([Event.COMPLETE, IOErrorEvent.IO_ERROR] : Array<String>))
			{
				info.addEventListener(type, function(_)
				{
					ends.push(type);
					if (ends.length < 2) return;
					Assert.equals(ends[0], ends[1]);
					async.done();
				});
			}
		}
		loader.loadFilePromise(new Promised(bytes));
		other.loadBytes(bytes);
	}

	@:timeout(10000)
	public function test_progress_loadsOther(async:Async):Void
	{
		// A listener loads something else at the first or at the second progress, of data that is read at once or later
		var loaders:Array<Loader> = [];
		var logs:Array<Array<String>> = [];
		for (isAsync in [false, true])
		{
			for (progress in 1...3)
			{
				var loader = new Loader();
				var count = 0;
				logs.push(eventsOf(loader));
				loaders.push(loader);
				loader.contentLoaderInfo.addEventListener(ProgressEvent.PROGRESS, function(_)
				{
					count++;
					if (count == progress) loader.loadBytes(image(6, 5));
				});
				if (isAsync)
				{
					var input = new SlowInput();
					var bytes = image();
					loader.loadFilePromise(new Promised(null, input));
					input.add(bytes, 0, bytes.length);
					input.dispatchEvent(new Event(Event.COMPLETE));
				}
				else
				{
					loader.loadFilePromise(new Promised(image()));
				}
			}
		}

		Timer.delay(function()
		{
			for (i in 0...loaders.length)
			{
				var loader = loaders[i];
				Assert.equals(1, loader.numChildren);
				Assert.equals(6, loader.contentLoaderInfo.width);
				Assert.equals(1, logs[i].filter(function(event) return event.indexOf("complete") == 0).length);
				loader.unload();
				Assert.equals(0, loader.numChildren);
			}
			async.done();
		}, 500);
	}

	private static function listeners(input:SlowInput):String
	{
		var types:Array<String> = [
			ProgressEvent.PROGRESS, ProgressEvent.SOCKET_DATA, Event.COMPLETE, Event.CLOSE, IOErrorEvent.IO_ERROR, SecurityErrorEvent.SECURITY_ERROR
		];
		return types.filter(function(type) return input.hasEventListener(type)).join(",");
	}

	@:timeout(10000)
	public function test_async(async:Async):Void
	{
		var bytes = image();
		var size:Int = bytes.length;
		var input = new SlowInput();
		var promise = new Promised(null, input);
		var loader = new Loader();
		var log = eventsOf(loader);
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(_)
		{
			Assert.equals('open,10/0,30/0,$size/0,$size/$size,complete 1', log.join(","));
			Assert.equals(4, loader.contentLoaderInfo.width);
			Assert.equals("", promise.calls.join(","));
			async.done();
		});
		loader.loadFilePromise(promise);
		Assert.equals("open", log.join(","));
		input.add(bytes, 0, 10);
		input.dispatchEvent(new ProgressEvent(ProgressEvent.PROGRESS, false, false, 10, size));
		input.add(bytes, 10, 20);
		input.dispatchEvent(new ProgressEvent(ProgressEvent.SOCKET_DATA, false, false, 20, 0));
		Assert.equals("open,10/0,30/0", log.join(","));

		// the last part can come with the end alone
		input.add(bytes, 30, size - 30);
		input.dispatchEvent(new Event(Event.COMPLETE));
		Assert.equals("", listeners(input));
		input.dispatchEvent(new Event(Event.CLOSE));
	}

	@:timeout(10000)
	public function test_async_close(async:Async):Void
	{
		// a socket ends with a close event
		var bytes = image();
		var size:Int = bytes.length;
		var input = new SlowInput();
		var loader = new Loader();
		var log = eventsOf(loader);
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(_)
		{
			Assert.equals('open,$size/0,$size/$size,complete 1', log.join(","));
			async.done();
		});
		loader.loadFilePromise(new Promised(null, input));
		input.add(bytes, 0, size);
		input.dispatchEvent(new ProgressEvent(ProgressEvent.SOCKET_DATA, false, false, size, 0));
		input.dispatchEvent(new Event(Event.CLOSE));
	}

	public function test_async_errors():Void
	{
		var loader = new Loader();
		var log = eventsOf(loader);
		var input = new SlowInput();
		var promise = new Promised(null, input);
		loader.loadFilePromise(promise);
		input.dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, "broken", 77));
		Assert.equals("open,ioError 77", log.join(","));
		Assert.equals("", listeners(input));
		Assert.equals("", promise.calls.join(","));

		log.splice(0, log.length);
		loader = new Loader();
		log = eventsOf(loader);
		loader.loadFilePromise(new Promised(null, input));
		input.dispatchEvent(new SecurityErrorEvent(SecurityErrorEvent.SECURITY_ERROR, false, false, "no", 78));
		Assert.equals("open,securityError 78", log.join(","));

		loader = new Loader();
		log = eventsOf(loader);
		promise = new Promised(null);
		promise.isAsyncValue = true;
		loader.loadFilePromise(promise);
		Assert.equals("open,ioError 2032", log.join(","));
	}

	public function test_async_closed():Void
	{
		var bytes = image();
		var loader = new Loader();
		var log = eventsOf(loader);
		var input = new SlowInput();
		loader.loadFilePromise(new Promised(null, input));
		input.add(bytes, 0, 10);
		input.dispatchEvent(new ProgressEvent(ProgressEvent.PROGRESS, false, false, 10, bytes.length));
		loader.close();
		input.dispatchEvent(new ProgressEvent(ProgressEvent.PROGRESS, false, false, 10, bytes.length));
		Assert.equals("", listeners(input));
		Assert.equals("open,10/0", log.join(","));

		// closed before the end and before an error
		for (event in [new Event(Event.COMPLETE), new IOErrorEvent(IOErrorEvent.IO_ERROR)])
		{
			loader.loadFilePromise(new Promised(null, input));
			loader.close();
			input.dispatchEvent(event);
			Assert.equals("", listeners(input));
		}
		Assert.equals("open,10/0,open,open", log.join(","));

		// closed in the open event: the promise is not opened at all
		loader = new Loader();
		loader.contentLoaderInfo.addEventListener(Event.OPEN, function(_) loader.close());
		var opened = false;
		var promise = new Promised(null, input);
		promise.onOpen = function() opened = true;
		loader.loadFilePromise(promise);
		Assert.isFalse(opened);
	}
	#end
}

private class Promised implements IFilePromise
{
	#if flash
	@:flash.property public var isAsync(get, never):Bool;
	@:flash.property public var relativePath(get, never):String;
	#else
	public var isAsync(get, never):Bool;
	public var relativePath(get, never):String;
	#end

	public var calls:Array<String> = [];
	public var isAsyncValue:Bool;
	public var onOpen:Void->Void;

	private var bytes:ByteArray;
	private var input:IDataInput;

	public function new(bytes:ByteArray, input:IDataInput = null)
	{
		this.bytes = bytes;
		this.input = input;
		isAsyncValue = input != null;
	}

	public function open():IDataInput
	{
		if (onOpen != null) onOpen();
		return input != null ? input : bytes;
	}

	public function close():Void
	{
		calls.push("close");
	}

	public function reportError(e:ErrorEvent):Void
	{
		calls.push("reportError");
	}

	private function get_isAsync():Bool
	{
		return isAsyncValue;
	}

	private function get_relativePath():String
	{
		return "image.png";
	}
}

#if !flash
// Gives its data as the test adds it
private class SlowInput extends EventDispatcher implements IDataInput
{
	public var bytesAvailable(get, never):UInt;
	public var endian(get, set):Endian;
	public var objectEncoding:ObjectEncoding;

	private var data:ByteArray = new ByteArray();

	public function new()
	{
		super();
	}

	public function add(bytes:ByteArray, offset:Int, length:Int):Void
	{
		var position = data.position;
		data.position = data.length;
		data.writeBytes(bytes, offset, length);
		data.position = position;
	}

	public function readBoolean():Bool
	{
		return data.readBoolean();
	}

	public function readByte():Int
	{
		return data.readByte();
	}

	public function readBytes(bytes:ByteArray, offset:Int = 0, length:Int = 0):Void
	{
		data.readBytes(bytes, offset, length);
	}

	public function readDouble():Float
	{
		return data.readDouble();
	}

	public function readFloat():Float
	{
		return data.readFloat();
	}

	public function readInt():Int
	{
		return data.readInt();
	}

	public function readMultiByte(length:Int, charSet:String):String
	{
		return data.readMultiByte(length, charSet);
	}

	public function readObject():Dynamic
	{
		return data.readObject();
	}

	public function readShort():Int
	{
		return data.readShort();
	}

	public function readUTF():String
	{
		return data.readUTF();
	}

	public function readUTFBytes(length:Int):String
	{
		return data.readUTFBytes(length);
	}

	public function readUnsignedByte():Int
	{
		return data.readUnsignedByte();
	}

	public function readUnsignedInt():Int
	{
		return data.readUnsignedInt();
	}

	public function readUnsignedShort():Int
	{
		return data.readUnsignedShort();
	}

	private function get_bytesAvailable():UInt
	{
		return data.bytesAvailable;
	}

	private function get_endian():Endian
	{
		return data.endian;
	}

	private function set_endian(value:Endian):Endian
	{
		return data.endian = value;
	}
}
#end
#else
class LoaderFilePromiseTest extends Test {}
#end
