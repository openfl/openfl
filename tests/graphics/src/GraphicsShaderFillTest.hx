package;

import openfl.display.GraphicsShaderFill;
import openfl.geom.Matrix;
import utest.Assert;
import utest.Test;

class GraphicsShaderFillTest extends Test
{
	public function test_argumentsLeftOut()
	{
		var fill = new GraphicsShaderFill();
		Assert.isNull(fill.shader);
		Assert.isNull(fill.matrix);

		var matrix = new Matrix(1, 0, 0, 1, 8, 4);
		fill.matrix = matrix;
		Assert.equals(8, fill.matrix.tx);
	}
}
