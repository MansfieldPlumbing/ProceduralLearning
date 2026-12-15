using System;
public static class SourceFactors {
 public static float[] Compose(float[] source,float[] components,float[] draws,float[] weight,float bias,float[] f0,int first,int count,bool harmonics,bool raisedNoise){int samples=source.Length;if(components.Length!=18*samples||draws.Length!=9*samples||f0.Length*300!=samples||weight.Length!=9)throw new ArgumentException("extent");float[] result=(float[])source.Clone();for(int t=first*300;t<(first+count)*300;t++){if(f0[t/300]<=10f)continue;float level=0;for(int h=0;h<9;h++){int k=t*9+h;float v=harmonics?components[k]:0f;float noise=raisedNoise?(0.1f/3f)*draws[k]:components[9*samples+k];v+=noise;level+=v*weight[h];}result[t]=MathF.Tanh(level+bias);}return result;}
}
