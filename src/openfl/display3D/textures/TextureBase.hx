package openfl.display3D.textures;

#if !flash
import openfl.display3D._internal.GLFramebuffer;
import openfl.display3D._internal.GLRenderbuffer;
import openfl.display3D._internal.GLTexture;
import openfl.display3D._internal.ATFGPUFormat;
import openfl.display._internal.SamplerState;
import openfl.display.BitmapData;
import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.geom.Point;
import openfl.utils.ByteArray;
import openfl.utils._internal.ArrayBufferView;
import openfl.utils._internal.Log;
import openfl.utils._internal.UInt8Array;
import haxe.Timer;
#if lime
import lime._internal.graphics.ImageCanvasUtil;
import lime.graphics.Image;
import lime.graphics.RenderContext;
#end

/**
	The TextureBase class is the base class for Context3D texture objects.

	**Note:** You cannot create your own texture classes using TextureBase. To add
	functionality to a texture class, extend either Texture or CubeTexture instead.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display._internal.SamplerState)
@:access(openfl.display3D.Context3D)
@:access(openfl.display.BitmapData)
@:access(openfl.display.Stage)
class TextureBase extends EventDispatcher
{
	@:noCompletion private static var __compressedFormats:Map<Int, Int>;
	@:noCompletion private static var __compressedFormatsAlpha:Map<Int, Int>;
	@:noCompletion private static var __supportsBGRA:Null<Bool> = null;
	@:noCompletion private static var __textureFormat:Int;
	@:noCompletion private static var __textureInternalFormat:Int;

	@:noCompletion private var __alphaTexture:TextureBase;
	// private var __compressedMemoryUsage:Int;
	@:noCompletion private var __context:Context3D;
	@:noCompletion private var __format:Int;
	@:noCompletion private var __glDepthRenderbuffer:GLRenderbuffer;
	@:noCompletion private var __glFramebuffer:GLFramebuffer;
	@:noCompletion private var __glStencilRenderbuffer:GLRenderbuffer;
	@:noCompletion private var __height:Int;
	@:noCompletion private var __internalFormat:Int;
	// Whether Flash has 2 bytes for each pixel in its format
	@:noCompletion private var __isPacked:Bool = false;
	@:noCompletion private var __levelMemory:Array<Int>;
	@:noCompletion private var __memoryUsage:Int = 0;
	@:noCompletion private var __optimizeForRenderToTexture:Bool;
	// private var __outputTextureMemoryUsage:Bool = false;
	@:noCompletion private var __samplerState:SamplerState;
	@:noCompletion private var __streamingLevels:Int;
	@SuppressWarnings("checkstyle:Dynamic") @:noCompletion private var __textureContext:#if lime RenderContext #else Dynamic #end;
	@:noCompletion private var __textureID:GLTexture;
	@:noCompletion private var __textureTarget:Int;
	@:noCompletion private var __width:Int;

	@:noCompletion private function new(context:Context3D)
	{
		super();

		__context = context;
		var gl = __context.gl;
		// __textureTarget = target;

		__textureID = gl.createTexture();
		__textureContext = __context.__context;

		__initFormats(context);

		__internalFormat = __textureInternalFormat;
		__format = __textureFormat;
	}

	/**
		Frees all GPU resources associated with this texture. After disposal, calling
		`upload()` or rendering with this object fails.
	**/
	public function dispose():Void
	{
		// There is none after dispose() on the context
		var gl = __context.gl;

		if (__alphaTexture != null)
		{
			__alphaTexture.dispose();
			__alphaTexture = null;
		}

		if (__textureID != null)
		{
			if (gl != null) gl.deleteTexture(__textureID);
			__textureID = null;
		}

		if (__glFramebuffer != null)
		{
			if (gl != null) gl.deleteFramebuffer(__glFramebuffer);
			__glFramebuffer = null;
		}

		if (__glDepthRenderbuffer != null)
		{
			if (gl != null) gl.deleteRenderbuffer(__glDepthRenderbuffer);
			__glDepthRenderbuffer = null;
		}

		if (__glStencilRenderbuffer != null)
		{
			if (gl != null) gl.deleteRenderbuffer(__glStencilRenderbuffer);
			__glStencilRenderbuffer = null;
		}

		if (__memoryUsage != 0)
		{
			__context.__changeMemoryUsage(-__memoryUsage);
			__memoryUsage = 0;
		}
		__levelMemory = null;
	}

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __getGLFramebuffer(enableDepthAndStencil:Bool, antiAlias:Int, surfaceSelector:Int):GLFramebuffer
	{
		var gl = __context.gl;

		if (__glFramebuffer == null)
		{
			__glFramebuffer = gl.createFramebuffer();
			__context.__bindGLFramebuffer(__glFramebuffer);
			gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, __textureID, 0);

			if (__context.__enableErrorChecking)
			{
				var code = gl.checkFramebufferStatus(gl.FRAMEBUFFER);

				if (code != gl.FRAMEBUFFER_COMPLETE)
				{
					Log.warn('Error: Context3D.setRenderToTexture status:${code} width:${__width} height:${__height}');
				}
			}
		}

		if (enableDepthAndStencil && __glDepthRenderbuffer == null)
		{
			__context.__bindGLFramebuffer(__glFramebuffer);

			if (Context3D.__glDepthStencil != 0)
			{
				__glDepthRenderbuffer = gl.createRenderbuffer();
				__glStencilRenderbuffer = __glDepthRenderbuffer;

				gl.bindRenderbuffer(gl.RENDERBUFFER, __glDepthRenderbuffer);
				gl.renderbufferStorage(gl.RENDERBUFFER, Context3D.__glDepthStencil, __width, __height);
				gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_STENCIL_ATTACHMENT, gl.RENDERBUFFER, __glDepthRenderbuffer);
			}
			else
			{
				__glDepthRenderbuffer = gl.createRenderbuffer();
				__glStencilRenderbuffer = gl.createRenderbuffer();

				gl.bindRenderbuffer(gl.RENDERBUFFER, __glDepthRenderbuffer);
				gl.renderbufferStorage(gl.RENDERBUFFER, gl.DEPTH_COMPONENT16, __width, __height);
				gl.bindRenderbuffer(gl.RENDERBUFFER, __glStencilRenderbuffer);
				gl.renderbufferStorage(gl.RENDERBUFFER, gl.STENCIL_INDEX8, __width, __height);

				gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, __glDepthRenderbuffer);
				gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.STENCIL_ATTACHMENT, gl.RENDERBUFFER, __glStencilRenderbuffer);
			}

			if (__context.__enableErrorChecking)
			{
				var code = gl.checkFramebufferStatus(gl.FRAMEBUFFER);

				if (code != gl.FRAMEBUFFER_COMPLETE)
				{
					Log.warn('Error: Context3D.setRenderToTexture status:${code} width:${__width} height:${__height}');
				}
			}

			gl.bindRenderbuffer(gl.RENDERBUFFER, null);
		}

		return __glFramebuffer;
	}

	#if lime
	// An image of another size is cut off, or leaves the rest of the texture transparent
	@:noCompletion private function __getFittingBitmapData(source:BitmapData):BitmapData
	{
		if (!source.__isValid || (source.width == __width && source.height == __height)) return source;

		var copy = new BitmapData(__width, __height, true, 0);
		copy.copyPixels(source, source.rect, new Point());
		return copy;
	}

	@:noCompletion private function __getImage(bitmapData:BitmapData):Image
	{
		var image = bitmapData.image;

		if (!bitmapData.__isValid || image == null)
		{
			return null;
		}

		#if (js && html5)
		ImageCanvasUtil.sync(image, false);
		#end

		#if (js && html5)
		var gl = __context.gl;

		if (image.type != DATA && !image.premultiplied)
		{
			gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, 1);
		}
		else if (!image.premultiplied && image.transparent)
		{
			gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, 0);
			image = image.clone();
			image.premultiplied = true;
		}

		// TODO: Some way to support BGRA on WebGL?

		if (image.format != RGBA32)
		{
			image = image.clone();
			image.format = RGBA32;
			image.buffer.premultiplied = true;
			#if openfl_power_of_two
			image.powerOfTwo = true;
			#end
		}
		#else
		if (#if openfl_power_of_two !image.powerOfTwo || #end (!image.premultiplied && image.transparent))
		{
			image = image.clone();
			image.premultiplied = true;
			#if openfl_power_of_two
			image.powerOfTwo = true;
			#end
		}
		#end

		return image;
	}
	#end

	// The pixels as OpenGL takes them: BGRA as in Flash, or with red and blue the other way around where it only has
	// RGBA. A browser gets them as they are.
	@:noCompletion private function __getPixels(data:ArrayBufferView):ArrayBufferView
	{
		#if (lime && (!js || !html5))
		if (data == null || __supportsBGRA) return data;

		var source = new UInt8Array(data.buffer, data.byteOffset, data.byteLength);
		var pixels = new UInt8Array(data.byteLength);

		for (i in 0...data.byteLength >> 2)
		{
			var position = i << 2;
			pixels[position] = source[position + 2];
			pixels[position + 1] = source[position + 1];
			pixels[position + 2] = source[position];
			pixels[position + 3] = source[position + 3];
		}

		return pixels;
		#else
		return data;
		#end
	}

	@:noCompletion private function __getTexture():GLTexture
	{
		return __textureID;
	}

	@:noCompletion private static function __initFormats(context:Context3D):Void
	{
		if (__supportsBGRA != null) return;

		var gl = context.gl;

		__textureInternalFormat = gl.RGBA;

		var bgraExtension:Dynamic = null;
		#if (!js || !html5)
		bgraExtension = gl.getExtension("EXT_bgra");
		if (bgraExtension == null) bgraExtension = gl.getExtension("EXT_texture_format_BGRA8888");
		if (bgraExtension == null) bgraExtension = gl.getExtension("APPLE_texture_format_BGRA8888");
		#end

		if (bgraExtension != null)
		{
			__supportsBGRA = true;
			__textureFormat = bgraExtension.BGRA_EXT;

			#if (lime && !ios && !tvos)
			if (context.__context.type == OPENGLES)
			{
				__textureInternalFormat = bgraExtension.BGRA_EXT;
			}
			#end
		}
		else
		{
			__supportsBGRA = false;
			__textureFormat = gl.RGBA;
		}

		__compressedFormats = new Map();
		__compressedFormatsAlpha = new Map();

		#if (js && html5)
		var dxtExtension = gl.getExtension("WEBGL_compressed_texture_s3tc");
		var etc1Extension = gl.getExtension("WEBGL_compressed_texture_etc1");
		var etc2Extension = gl.getExtension("WEBGL_compressed_texture_etc");
		// WEBGL_compressed_texture_pvrtc is not available on iOS Safari
		var pvrtcExtension = gl.getExtension("WEBKIT_WEBGL_compressed_texture_pvrtc");
		#else
		var dxtExtension = gl.getExtension("EXT_texture_compression_s3tc");
		var etc1Extension = gl.getExtension("OES_compressed_ETC1_RGB8_texture");
		var pvrtcExtension = gl.getExtension("IMG_texture_compression_pvrtc");
		#end

		if (dxtExtension != null)
		{
			__compressedFormats[ATFGPUFormat.DXT] = dxtExtension.COMPRESSED_RGBA_S3TC_DXT1_EXT;
			__compressedFormatsAlpha[ATFGPUFormat.DXT] = dxtExtension.COMPRESSED_RGBA_S3TC_DXT5_EXT;
		}

		if (etc1Extension != null)
		{
			#if (js && html5)
			__compressedFormats[ATFGPUFormat.ETC1] = etc1Extension.COMPRESSED_RGB_ETC1_WEBGL;
			__compressedFormatsAlpha[ATFGPUFormat.ETC1] = etc1Extension.COMPRESSED_RGB_ETC1_WEBGL;
			#else
			__compressedFormats[ATFGPUFormat.ETC1] = etc1Extension.ETC1_RGB8_OES;
			__compressedFormatsAlpha[ATFGPUFormat.ETC1] = etc1Extension.ETC1_RGB8_OES;
			#end
		}

		#if (js && html5)
		if (etc2Extension != null)
		{
			if ((etc2Extension : Dynamic).COMPRESSED_RGB8_ETC2 != null) __compressedFormats[ATFGPUFormat.ETC2] = (etc2Extension : Dynamic).COMPRESSED_RGB8_ETC2;
			else if ((gl : Dynamic).COMPRESSED_RGB8_ETC2 != null) __compressedFormats[ATFGPUFormat.ETC2] = (gl : Dynamic).COMPRESSED_RGB8_ETC2;

			if ((etc2Extension : Dynamic).COMPRESSED_RGBA8_ETC2_EAC != null) __compressedFormatsAlpha[ATFGPUFormat.ETC2] = (etc2Extension : Dynamic)
				.COMPRESSED_RGBA8_ETC2_EAC;
			else if ((gl : Dynamic).COMPRESSED_RGBA8_ETC2_EAC != null) __compressedFormatsAlpha[ATFGPUFormat.ETC2] = (gl : Dynamic).COMPRESSED_RGBA8_ETC2_EAC;
		}
		else
		{
			// Fallback: WebGL2 ETC2 may not use an extension object
			if ((gl : Dynamic).COMPRESSED_RGB8_ETC2 != null) __compressedFormats[ATFGPUFormat.ETC2] = (gl : Dynamic).COMPRESSED_RGB8_ETC2;
			if ((gl : Dynamic).COMPRESSED_RGBA8_ETC2_EAC != null) __compressedFormatsAlpha[ATFGPUFormat.ETC2] = (gl : Dynamic).COMPRESSED_RGBA8_ETC2_EAC;
		}
		#end

		if (pvrtcExtension != null)
		{
			__compressedFormats[ATFGPUFormat.PVRTC] = pvrtcExtension.COMPRESSED_RGB_PVRTC_4BPPV1_IMG;
			__compressedFormatsAlpha[ATFGPUFormat.PVRTC] = pvrtcExtension.COMPRESSED_RGBA_PVRTC_4BPPV1_IMG;
		}
	}

	/**
		Records how many bytes a level of the texture holds now, for `Context3D.totalGPUMemory`.
	**/
	@:noCompletion private function __setLevelMemory(level:Int, bytes:Int, side:Int = 0):Void
	{
		if (__levelMemory == null) __levelMemory = [];

		var index = side * 32 + level;
		var previous = index < __levelMemory.length ? __levelMemory[index] : 0;
		if (bytes == previous) return;

		__levelMemory[index] = bytes;
		__memoryUsage += bytes - previous;
		__context.__changeMemoryUsage(bytes - previous);
	}

	@:noCompletion private function __setSamplerState(state:SamplerState):Bool
	{
		if (!state.equals(__samplerState))
		{
			var gl = __context.gl;

			if (__textureTarget == __context.gl.TEXTURE_CUBE_MAP) __context.__bindGLTextureCubeMap(__textureID);
			else
				__context.__bindGLTexture2D(__textureID);

			var wrapModeS = 0, wrapModeT = 0;

			switch (state.wrap)
			{
				case CLAMP:
					wrapModeS = gl.CLAMP_TO_EDGE;
					wrapModeT = gl.CLAMP_TO_EDGE;
				case CLAMP_U_REPEAT_V:
					wrapModeS = gl.CLAMP_TO_EDGE;
					wrapModeT = gl.REPEAT;
				case REPEAT:
					wrapModeS = gl.REPEAT;
					wrapModeT = gl.REPEAT;
				case REPEAT_U_CLAMP_V:
					wrapModeS = gl.REPEAT;
					wrapModeT = gl.CLAMP_TO_EDGE;
				default:
					throw new Error("wrap bad enum");
			}

			var magFilter = 0, minFilter = 0;

			switch (state.filter)
			{
				case NEAREST:
					magFilter = gl.NEAREST;
				default:
					magFilter = gl.LINEAR;
			}

			switch (state.mipfilter)
			{
				case MIPLINEAR:
					minFilter = state.filter == NEAREST ? gl.NEAREST_MIPMAP_LINEAR : gl.LINEAR_MIPMAP_LINEAR;
				case MIPNEAREST:
					minFilter = state.filter == NEAREST ? gl.NEAREST_MIPMAP_NEAREST : gl.LINEAR_MIPMAP_NEAREST;
				case Context3DMipFilter.MIPNONE:
					minFilter = state.filter == NEAREST ? gl.NEAREST : gl.LINEAR;
				default:
					throw new Error("mipfiter bad enum");
			}

			gl.texParameteri(__textureTarget, gl.TEXTURE_MIN_FILTER, minFilter);
			gl.texParameteri(__textureTarget, gl.TEXTURE_MAG_FILTER, magFilter);
			gl.texParameteri(__textureTarget, gl.TEXTURE_WRAP_S, wrapModeS);
			gl.texParameteri(__textureTarget, gl.TEXTURE_WRAP_T, wrapModeT);

			if (state.lodBias != 0.0)
			{
				// TODO
				// throw new IllegalOperationError("Lod bias setting not supported yet");
			}

			if (__samplerState == null) __samplerState = state.clone();
			__samplerState.copyFrom(state);

			return true;
		}

		return false;
	}

	// OpenGL takes the pixels during the call, in the order of the calls. Only the event comes later, once the program had the
	// chance to listen for it
	@:noCompletion private function __uploadFromBitmapDataAsync(source:BitmapData, upload:BitmapData->Void):Void
	{
		if (source == null)
		{
			throw new TypeError("Error #2007: Parameter source must be non-null.", 2007);
		}

		// Nothing tells that the texture was disposed, as in Flash
		if (__textureID == null) return;

		var event:Event = null;

		if (!source.__isValid)
		{
			event = new ErrorEvent(ErrorEvent.ERROR, false, false, "Error #2015: Invalid BitmapData.", 2015);
		}
		else
		{
			upload(__getFittingBitmapData(source));
			event = new Event(Event.TEXTURE_READY);
		}

		Timer.delay(function() dispatchEvent(event), 1);
	}

	// Whether there are enough bytes behind the offset
	@:noCompletion private function __hasBytes(data:ByteArray, byteArrayOffset:UInt, size:Int):Bool
	{
		if (data == null)
		{
			throw new TypeError("Error #2007: Parameter data must be non-null.", 2007);
		}

		return data.length >= size && byteArrayOffset <= data.length - size;
	}

	#if lime
	// The pixels for `uploadFromByteArray()`, or null when there are none. It takes 4 bytes for each pixel in all formats.
	@:noCompletion private function __getPixelsFromByteArray(data:ByteArray, byteArrayOffset:UInt, width:Int, height:Int):ArrayBufferView
	{
		var size = width * height * 4;
		var isComplete = __hasBytes(data, byteArrayOffset, size);

		if (!isComplete)
		{
			// TODO: Throw RangeError 3669 in OpenFL 10, like Flash
			Log.warn('uploadFromByteArray() needs $size bytes behind byteArrayOffset for ${width}x$height pixels, and there are not as many');
		}

		#if (js && !display)
		if (byteArrayOffset == 0)
		{
			return @:privateAccess (data : ByteArrayData).b;
		}
		#end

		if (byteArrayOffset > data.length) return null;

		#if !js
		// A browser refuses too few bytes, but OpenGL would read on behind their end
		if (!isComplete)
		{
			var pixels = new UInt8Array(size);
			var available:Int = data.length - byteArrayOffset;

			for (i in 0...size)
			{
				pixels[i] = i < available ? data[byteArrayOffset + i] : 0;
			}

			return pixels;
		}
		#end

		return new UInt8Array(data.toArrayBuffer(), byteArrayOffset);
	}
	#end

	@:noCompletion private function __uploadFromByteArrayAsync(data:ByteArray, byteArrayOffset:UInt, upload:Void->Void):Void
	{
		if (!__hasBytes(data, byteArrayOffset, __width * __height * (__isPacked ? 2 : 4)))
		{
			throw new RangeError("Error #3669: Bad input size.", 3669);
		}

		if (__textureID == null) return;

		upload();
		Timer.delay(function() dispatchEvent(new Event(Event.TEXTURE_READY)), 1);
	}

	#if lime
	@:noCompletion private function __uploadFromImage(image:Image):Void
	{
		var gl = __context.gl;
		var internalFormat:Int;
		var format:Int;

		if (__textureTarget != gl.TEXTURE_2D) return;

		if (image.buffer.bitsPerPixel == 1)
		{
			internalFormat = gl.ALPHA;
			format = gl.ALPHA;
		}
		else
		{
			internalFormat = TextureBase.__textureInternalFormat;
			format = TextureBase.__textureFormat;
		}

		__context.__bindGLTexture2D(__textureID);

		#if (js && html5)
		if (image.type != DATA && !image.premultiplied)
		{
			gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, 1);
		}
		else if (!image.premultiplied && image.transparent)
		{
			gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, 1);
			// gl.pixelStorei (gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, 0);
			// textureImage = textureImage.clone ();
			// textureImage.premultiplied = true;
		}

		if (image.type == DATA)
		{
			gl.texImage2D(gl.TEXTURE_2D, 0, internalFormat, image.buffer.width, image.buffer.height, 0, format, gl.UNSIGNED_BYTE, image.data);
		}
		else
		{
			gl.texImage2D(gl.TEXTURE_2D, 0, internalFormat, format, gl.UNSIGNED_BYTE, image.src);
		}
		#else
		gl.texImage2D(gl.TEXTURE_2D, 0, internalFormat, image.buffer.width, image.buffer.height, 0, format, gl.UNSIGNED_BYTE,
			image.format == BGRA32 ? __getPixels(image.data) : image.data);
		#end

		__context.__bindGLTexture2D(null);
	}
	#end

	// ATF's ETC1 blocks have no alpha channel, so compressed textures with alpha keep it in a
	// separate texture on devices that use ETC1; shaders need an extra sampler for it there.
	@:noCompletion private static function __usesSeparateAlphaTextures(context:Context3D):Bool
	{
		__initFormats(context);
		return __compressedFormatsAlpha.exists(ATFGPUFormat.ETC1);
	}
}
#else
typedef TextureBase = flash.display3D.textures.TextureBase;
#end
