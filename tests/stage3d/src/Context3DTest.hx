package;

#if !flash
import lime.utils.UInt8Array;
#end
import openfl.display3D.Context3D;
import openfl.display3D.Context3DTextureFormat;
import openfl.Lib;
import utest.Assert;
import utest.Test;
import Stage3DTest;

#if integration
@:depends(Stage3DTest)
#end
class Context3DTest extends Test
{
	#if !integration
	@Ignored
	#end
	public function test_driverInfo()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.driverInfo;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_enableErrorChecking()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.enableErrorChecking;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_clear()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			#if !neko
			var exists = context3D.clear;

			Assert.notNull(exists);
			#end
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_configureBackBuffer()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			#if !neko
			var exists = context3D.configureBackBuffer;

			Assert.notNull(exists);
			#end
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_createCubeTexture()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.createCubeTexture;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_createIndexBuffer()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.createIndexBuffer;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_createProgram()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			#if !flash
			var exists = context3D.createProgram;

			Assert.notNull(exists);
			#end
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_createRectangleTexture()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.createRectangleTexture;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_createTexture()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.createTexture;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_createVertexBuffer()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.createVertexBuffer;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_dispose()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.dispose;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_drawToBitmapData()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.drawToBitmapData;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_drawTriangles()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.drawTriangles;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_present()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.present;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setBlendFactors()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setBlendFactors;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setColorMask()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setColorMask;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setCulling()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setCulling;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setDepthTest()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setDepthTest;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setProgram()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setProgram;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setProgramConstantsFromByteArray()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setProgramConstantsFromByteArray;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setProgramConstantsFromMatrix()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setProgramConstantsFromMatrix;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setProgramConstantsFromVector()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setProgramConstantsFromVector;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setRenderToBackBuffer()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setRenderToBackBuffer;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setRenderToTexture()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setRenderToTexture;

			Assert.notNull(exists);
		}
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_setRenderToTexture_enablesDepthAndStencilOnSameTexture()
	{
		#if !flash
		var stage = Lib.current.stage;
		var context3D = stage != null ? stage.context3D : null;

		if (context3D != null)
		{
			var texture = context3D.createRectangleTexture(64, 64, BGRA, false);

			context3D.setRenderToTexture(texture, false);
			context3D.clear(0, 0, 0, 0);

			Assert.notNull(@:privateAccess texture.__glFramebuffer);
			Assert.isNull(@:privateAccess texture.__glDepthRenderbuffer);

			context3D.setRenderToTexture(texture, true);
			context3D.clear(0, 0, 0, 0);

			Assert.notNull(@:privateAccess texture.__glDepthRenderbuffer);
			Assert.isTrue(@:privateAccess context3D.__contextState.renderToTextureDepthStencil);

			context3D.setRenderToBackBuffer();
			texture.dispose();
		}
		else
		{
			Assert.pass();
		}
		#end
	}
	#if flash
	@Ignored
	#end
	public function test_setRenderToTexture_keepsTargetWhenTextureIsCreated()
	{
		#if !flash
		var stage = Lib.current.stage;
		var context3D = stage != null ? stage.context3D : null;

		if (context3D != null)
		{
			var target = context3D.createRectangleTexture(4, 4, BGRA, false);

			context3D.setRenderToTexture(target);
			context3D.clear(1, 0, 0, 1);

			var other = context3D.createRectangleTexture(4, 4, BGRA, true);

			context3D.clear(0, 1, 0, 1);

			var pixel = new UInt8Array(4);
			@:privateAccess context3D.__bindGLFramebuffer(target.__glFramebuffer);
			@:privateAccess context3D.gl.readPixels(0, 0, 1, 1, context3D.gl.RGBA, context3D.gl.UNSIGNED_BYTE, pixel);

			Assert.equals(0, pixel[0]);
			Assert.equals(255, pixel[1]);

			context3D.setRenderToBackBuffer();
			other.dispose();
			target.dispose();
		}
		else
		{
			Assert.pass();
		}
		#end
	}


	#if !integration
	@Ignored
	#end
	public function test_setSamplerStateAt()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setSamplerStateAt;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setScissorRectangle()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setStencilActions;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setStencilReferenceValue()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setStencilReferenceValue;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setTextureAt()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setTextureAt;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_setVertexBufferAt()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var exists = context3D.setVertexBufferAt;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_totalGPUMemory()
	{
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var before = context3D.totalGPUMemory;

			var texture = context3D.createTexture(64, 32, Context3DTextureFormat.BGRA, false);
			var vertexBuffer = context3D.createVertexBuffer(10, 4);
			var indexBuffer = context3D.createIndexBuffer(6);

			// What this context created, not the memory the whole system uses
			Assert.equals(before + 64 * 32 * 4 + 10 * 4 * 4 + 6 * 2, context3D.totalGPUMemory);

			texture.dispose();
			vertexBuffer.dispose();
			indexBuffer.dispose();

			Assert.equals(before, context3D.totalGPUMemory);
		}
		#end
	}
}
