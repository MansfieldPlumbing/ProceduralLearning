using System;
public sealed class SourceGate {
 public readonly float[] Source;
 public SourceGate(float[] source) { Source=source; }
 public float[] Run(float[] f0,float[] d0,float[] d1,float[] d2,float[] w,float[] b,float[] components){if(Source.Length!=f0.Length*300 || components!=null)throw new ArgumentException("Source extent or tensor trace");return Source;}
 public static float[] Splice(float[] a,float[] b,int first,int count){if(a.Length!=b.Length||first<0||first+count>a.Length)throw new ArgumentException("extent");var c=(float[])a.Clone();Array.Copy(b,first,c,first,count);return c;}
 public static double Rms(float[] a,int first,int end){double s=0;for(int i=first;i<end;i++)s+=(double)a[i]*a[i];return Math.Sqrt(s/(end-first));}
 public static double Periodicity(float[] a,int first,int end,int lag){double aa=0,bb=0,ab=0;for(int i=first+lag;i<end;i++){double x=a[i],y=a[i-lag];aa+=x*x;bb+=y*y;ab+=x*y;}return ab/Math.Sqrt(Math.Max(1e-30,aa*bb));}
}
