"""Small Blender export test exercising the authoring primitives and pivots."""
def create(a):
    a.asset("studio", 0)
    a.box((0,1,0),(2,2,2),"paint","auto",bevel=.12)
    a.face([(0,1,1.1),(1,1,1.1),(1,2,1.1)],"accent","trim")
    a.part("axle",(-1,.5,0))
    a.tube((-1.2,.5,0),(-1,.5,0),.5,0x18191e,"rubber",12)
    a.beam((-1,.3,0),(-1,.7,0),.1,0x989898,"metal")
