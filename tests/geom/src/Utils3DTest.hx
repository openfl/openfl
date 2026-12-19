package;

import openfl.geom.Matrix3D;
import openfl.geom.Utils3D;
import openfl.geom.Vector3D;
import openfl.Vector;
import utest.Assert;
import utest.Test;

class Utils3DTest extends Test
{
	public function test_projectVector()
	{
		// TODO: Confirm functionality

		var exists = Utils3D.projectVector;

		Assert.notNull(exists);
	}

	public function test_projectVectors()
	{
		// TODO: Confirm functionality

		var exists = Utils3D.projectVectors;

		Assert.notNull(exists);
	}

	#if !flash
	public function test_pointTowards()
	{
		// AIR 32 (air-oracle) gives these: the matrix's rotation turned by percent (0 to 1) of the shortest
		// turn toward the one Matrix3D.pointAt() sets, at the matrix's position, with no scale; a new matrix
		var matrix = scaledMoved();
		var result = Utils3D.pointTowards(0.5, matrix, new Vector3D(-5, 3, 2));
		Assert.notEquals(matrix, result);
		Assert.equals(2.0, matrix.rawData[0]);
		check(new Matrix3D(), 0, new Vector3D(10, 0, 0), null, null, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
		check(new Matrix3D(), 0.25, new Vector3D(10, 0, 0), null, null, [0.9106836318969727, -0.24401691555976868, -0.333333283662796, 0, 0.333333283662796,
			0.9106836318969727, 0.24401691555976868, 0, 0.24401691555976868, -0.333333283662796, 0.9106836318969727, 0, 0, 0, 0, 1]);
		check(new Matrix3D(), 0.5, new Vector3D(10, 0, 0), null, null, [0.6666666865348816, -0.3333333134651184, -0.6666666269302368, 0, 0.6666666269302368,
			0.6666666865348816, 0.3333333134651184, 0, 0.3333333134651184, -0.6666666269302368, 0.6666666865348816, 0, 0, 0, 0, 1]);
		check(new Matrix3D(), 1, new Vector3D(10, 0, 0), null, null, [0, 0, -1, 0, 1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 0, 1]);
		check(turnedZ(), 0, new Vector3D(5, 10, 20), new Vector3D(0, 0, 1), new Vector3D(0, 1, 0), [0.9063078165054321, 0.42261824011802673, 0, 0,
			-0.42261824011802673, 0.9063078165054321, 0, 0, 0, 0, 1, 0, 4, 5, 6, 1]);
		check(turnedZ(), 0.3, new Vector3D(5, 10, 20), new Vector3D(0, 0, 1), new Vector3D(0, 1, 0), [0.3167709410190582, 0.9436735510826111,
			-0.09558384120464325, 0, -0.9397293925285339, 0.32591763138771057, 0.10337407141923904, 0, 0.12870384752750397, 0.05707705765962601,
			0.9900391697883606, 0, 4, 5, 6, 1]);
		check(turnedZ(), 0.5, new Vector3D(5, 10, 20), new Vector3D(0, 0, 1), new Vector3D(0, 1, 0), [-0.2192186713218689, 0.9703493714332581,
			-0.10181070864200592, 0, -0.9604468941688538, -0.1962541788816452, 0.19755063951015472, 0, 0.17171235382556915, 0.14109055697917938,
			0.9749914407730103, 0, 4, 5, 6, 1]);
		check(turnedZ(), 1, new Vector3D(5, 10, 20), new Vector3D(0, 0, 1), new Vector3D(0, 1, 0), [-0.9974586963653564, 0, 0.07124704122543335, 0,
			0.023908941075205803, -0.9420124292373657, 0.33472520112991333, 0, 0.06711560487747192, 0.3355780243873596, 0.9396184682846069, 0, 4, 5, 6, 1]);
		check(scaledMoved(), 0, new Vector3D(-5, 3, 2), null, null, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 1, 1, 1]);
		check(scaledMoved(), 0.5, new Vector3D(-5, 3, 2), null, null, [0.7417925596237183, 0.23423603177070618, 0.6283926367759705, 0, -0.5237897634506226,
			0.7875098586082458, 0.32476532459259033, 0, -0.418793648481369, -0.5700541138648987, 0.7068593502044678, 0, 1, 1, 1, 1]);
		check(scaledMoved(), 1, new Vector3D(-5, 3, 2), null, null, [0.16439887881278992, 0, 0.986393928527832, 0, -0.9370425939559937, 0.31234750151634216,
			0.1561737358570099, 0, -0.3080976903438568, -0.9499679803848267, 0.051349520683288574, 0, 1, 1, 1, 1]);
		check(scaledMoved(), 1.5, new Vector3D(-5, 3, 2), null, null, [0.16439887881278992, 0, 0.986393928527832, 0, -0.9370425939559937, 0.31234750151634216,
			0.1561737358570099, 0, -0.3080976903438568, -0.9499679803848267, 0.051349520683288574, 0, 1, 1, 1, 1]);
		check(scaledMoved(), -0.5, new Vector3D(-5, 3, 2), null, null, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 1, 1, 1]);
		check(turned170(), 0.5, new Vector3D(10, 0, 0), null, null, [-0.7109423875808716, -0.25279510021209717, -0.6562439203262329, 0, 0.5965512990951538,
			-0.7109423875808716, -0.372408390045166, 0, -0.372408390045166, -0.6562439203262329, 0.6562438011169434, 0, 0, 0, 0, 1]);
		check(moved(), 0.5, new Vector3D(1, 2, 3), null, null, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 2, 3, 1]);
		check(moved(), 0.5, new Vector3D(1, -8, 3), null, null, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 2, 3, 1]);
		check(new Matrix3D(), 0.5, new Vector3D(3, 4, 5), new Vector3D(0, 0, -1), new Vector3D(0, -1, 0), [0.25994011759757996, 0.22740070521831512,
			0.9384668469429016, 0, -0.34335756301879883, 0.9301257729530334, -0.13027510046958923, 0, -0.9025169014930725, -0.2883659899234772,
			0.31985676288604736, 0, 0, 0, 0, 1]);
		check(new Matrix3D(Vector.ofArray([2.0, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1])), 1, new Vector3D(10, 20, 30), null, null, [0.9838699102401733,
			0, -0.17888544499874115, 0, 0.15464892983436584, 0.5026090741157532, 0.8505691885948181, 0, 0.08990944921970367, -0.8645138144493103,
			0.49450191855430603, 0, 6, 7, 8, 1]);

		// The two quaternions in opposite halves: the turn is still the shorter one
		check(turned170(), 0.25, new Vector3D(10, 0, 0), null, null, [-0.9406668543815613, -0.11023901402950287, -0.32092592120170593, 0,
			0.20300592482089996, -0.9406668543815613, -0.27190932631492615, 0, -0.27190932631492615, -0.32092592120170593, 0.9072331190109253, 0, 0, 0,
			0, 1]);
		check(turned170(), 0.7, new Vector3D(10, 0, 0), null, null, [-0.4375990033149719, -0.23508453369140625, -0.8678954839706421, 0,
			0.8449558019638062, -0.4375990033149719, -0.30750128626823425, 0, -0.30750128626823425, -0.8678954839706421, 0.3901287317276001, 0, 0, 0,
			0, 1]);

		// From a turn about an axis leaning every way
		var turned = new Matrix3D(Vector.ofArray([0.6683027804232151, 0.6652323091576203, -0.33292246624615196, 0.0, -0.5631716262109173, 0.7448482926332424,
			0.3578250136481442, 0.0, 0.48601349066620647, -0.05164296480803504, 0.8724241463166212, 0.0, 1.0, -2.0, 3.0, 1.0]));
		check(turned, 0.5, new Vector3D(7, 8, 9), null, null, [0.7927157878875732, 0.3333263695240021, -0.5103873014450073, 0, -0.061718493700027466,
			0.8768449425697327, 0.4767953157424927, 0, 0.6064590215682983, -0.34646284580230713, 0.7156611680984497, 0, 1, -2, 3, 1]);
		check(turned, 0.3, new Vector3D(-4, 2, 10), new Vector3D(1, 0, 0), new Vector3D(0, 0, 1), [0.49968695640563965, 0.8471279740333557,
			0.18079617619514465, 0, -0.8580268025398254, 0.4554511308670044, 0.23739100992679596, 0, 0.11875668913125992, -0.27374914288520813,
			0.9544413089752197, 0, 1, -2, 3, 1]);

		// Toward the orientation it has, it keeps it
		check(new Matrix3D(), 0.5, new Vector3D(0, 0, 10), new Vector3D(0, 0, 1), new Vector3D(0, -1, 0), [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);

		// Into an output matrix
		var output = new Matrix3D();
		Assert.equals(output, Utils3D.pointTowardsToOutput(1, new Matrix3D(), new Vector3D(10, 0, 0), null, null, output));
		Assert.floatEquals(-1, output.rawData[2], 1e-9);
	}

	private static function check(matrix:Matrix3D, percent:Float, pos:Vector3D, at:Vector3D, up:Vector3D, expected:Array<Float>, ?p:haxe.PosInfos):Void
	{
		var result = Utils3D.pointTowards(percent, matrix, pos, at, up);

		for (k in 0...16)
		{
			Assert.floatEquals(expected[k], result.rawData[k], 2e-6 * Math.max(1, Math.abs(expected[k])), percent + " rawData " + k, p);
		}
	}

	private static function moved():Matrix3D
	{
		var m = new Matrix3D();
		m.appendTranslation(1, 2, 3);
		return m;
	}

	private static function scaledMoved():Matrix3D
	{
		var m = new Matrix3D();
		m.appendScale(2, 3, 4);
		m.appendTranslation(1, 1, 1);
		return m;
	}

	private static function turnedZ():Matrix3D
	{
		var m = new Matrix3D();
		m.appendRotation(25, Vector3D.Z_AXIS);
		m.appendTranslation(4, 5, 6);
		return m;
	}

	private static function turned170():Matrix3D
	{
		var m = new Matrix3D();
		m.appendRotation(170, Vector3D.Z_AXIS);
		return m;
	}
	#end
}
