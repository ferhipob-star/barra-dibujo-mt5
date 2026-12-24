#ifndef DTB_GEOMETRY_MQH
#define DTB_GEOMETRY_MQH

#include "Defines.mqh"

double DistanceToSegment(const StrokePoint &p, const StrokePoint &a, const StrokePoint &b)
  {
   const double dx = b.x - a.x;
   const double dy = b.y - a.y;
   const double lengthSquared = dx * dx + dy * dy;
   double t = 0.0;
   if(lengthSquared > 0.0)
      t = MathMax(0.0, MathMin(1.0, ((p.x - a.x) * dx + (p.y - a.y) * dy) / lengthSquared));
   const double ex = p.x - (a.x + t * dx);
   const double ey = p.y - (a.y + t * dy);
   return MathSqrt(ex * ex + ey * ey);
  }

// Ramer-Douglas-Peucker en píxeles, iterativo para no depender de la profundidad de recursión.
// keep[i] queda en true para los puntos que sobreviven; devuelve cuántos son.
int SimplifyStroke(const StrokePoint &points[], const int count, const double tolerance, bool &keep[])
  {
   ArrayResize(keep, count);
   ArrayInitialize(keep, false);
   if(count <= 0)
      return 0;
   keep[0] = true;
   keep[count - 1] = true;

   int stack[];
   ArrayResize(stack, 2 * count);
   int top = 0;
   stack[top++] = 0;
   stack[top++] = count - 1;

   while(top > 0)
     {
      const int last = stack[--top];
      const int first = stack[--top];
      double maxDistance = 0.0;
      int farthest = -1;
      for(int i = first + 1; i < last; i++)
        {
         const double distance = DistanceToSegment(points[i], points[first], points[last]);
         if(distance > maxDistance)
           {
            maxDistance = distance;
            farthest = i;
           }
        }
      if(farthest < 0 || maxDistance <= tolerance)
         continue;
      keep[farthest] = true;
      stack[top++] = first;
      stack[top++] = farthest;
      stack[top++] = farthest;
      stack[top++] = last;
     }

   int kept = 0;
   for(int i = 0; i < count; i++)
      if(keep[i])
         kept++;
   return kept;
  }

#endif
