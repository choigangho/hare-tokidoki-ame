"""Photo observations in the park. The fork goes around the grass, not across it."""
from arcade_end import junction
from east_passage import cap
from field import section as s


def cross_park(g,nodes,node,extra,path,entrance):
    # N007 h225 and h270. The two entrance posts frame an opening
    # that broadens rapidly past the trees along the drop.
    clearing=node([355.70,291.90,34.13])
    middle=[[358.73,294.911],[358.28,286.896],[358.01,286.636],[354.014,288.151],
            [353.797,289.356],[353.344,289.711],[352.631,289.873],
            [352.789,297.951],[354.34,298.08],[355.82,297.79],
            [356.098,297.484],[356.202,296.57],[356.325,295.764],[356.51,295.21],
            [356.79,294.854],[357.18,294.709],[357.74,294.801]]
    fork=node([349.495,291.11,34.075])
    patch=[[351.511,297.791],[350.437,288.742],[350.349,287.149],
           [348.078,286.588],[347.253,288.094],[349.42,297.518]]
    entrance(path,2,[
        s([344.85,295.754],[344.0,292.27],34.11),
        s([345.86,296.323],[344.602,291.819],34.10),
        s([346.867,296.824],[345.3,290.873],34.082),
        s([348.027,297.242],[346.12,289.819],34.068),
        s([348.74,297.399],[346.768,288.884],34.067)],fork)
    cap(nodes,path,patch,4,path['rows'])
    branch=junction(g,nodes[fork],patch,'N007 h180 h225 / worn western track estimated')
    lane=extra('park:lawn','골목')
    branch(lane,0,[
        s([351.793,297.819],[350.745,289.151],34.083),
        s([352.061,297.86],[351.205,289.568],34.099),
        s([352.372,297.906],[351.837,289.818],34.116)],clearing)
    cap(nodes,lane,middle,6,lane['rows'])
    # N007 h000/045 and N006 h225/315. Gravel spreads to the hedge.
    # At the far end it runs behind the paired trunks, then turns to
    # the drains. The additional arm follows the lower paving.
    east=extra('park:clearing','골목')
    low=extra('park:lower','골목')
    split=junction(g,nodes[clearing],middle,'N007 grass and shade / gravel extent estimated',[0,2,6])
    turn=node([369.61,291.56,33.895])
    drains=[[371.352,289.864],[369.985,289.695],[369.239,289.878],[367.147,289.881],
            [366.59,290.969],[367.399,299.779],[368.327,299.93],[369.978,300.043],
            [371.428,299.82],[372.729,298.685],[372.958,296.721],[372.448,294.634],
            [372.362,293.321],[372.396,292.292],[372.313,291.416],[372.075,290.948],
            [371.598,290.636],[371.363,290.192]]
    split(east,0,[
        s([359.80,295.077],[358.918,287.345],34.15),
        s([360.932,295.476],[359.842,287.632],34.168),
        s([361.93,295.81],[360.738,287.761],34.18),
        s([363.166,296.615],[361.731,287.927],34.19),
        s([364.21,297.832],[362.754,288.248],34.197),
        s([364.94,298.805],[363.427,288.792],34.186),
        s([365.48,299.404],[363.86,289.448],34.168),
        s([365.907,299.659],[364.117,290.084],34.149),
        s([366.244,299.756],[364.446,290.509],34.131),
        s([366.516,299.792],[364.997,290.632],34.107),
        s([366.824,299.792],[365.615,290.776],34.089),
        s([367.109,299.791],[366.141,290.861],34.063)],turn)
    cap(nodes,east,drains,4,east['rows'])
    # The lower path can be seen from both ends. Keep clear of the
    # pavilion footprint and the pole. The back of the bench is hidden.
    # N007 h135 and h180: short cut between two different patches
    # of grass, and a second route against the fence to the pavilion.
    divide=node([349.348,284.83,34.056])
    small=[[351.3,286.52],[351.056,284.902],[350.497,284.069],
           [348.16,283.251],[348.016,284.31],[347.993,285.724],[350.741,286.425]]
    rail=extra('park:rail','골목')
    branch(rail,2,[s([350.607,286.707],[347.992,286.143],34.066)],divide)
    cap(nodes,rail,small,5,rail['rows'])
    through=junction(g,nodes[divide],small,'N007 h135 h180 / railing and west edge estimated',[0,2,5])

    crossing=node([355.938,285.927,34.061])
    gap=[[356.812,285.181],[356.062,285.234],[355.09,285.013],
         [353.55,285.052],[353.488,286.477],[353.824,287.129],[357.169,286.232]]
    notch=extra('park:gap','골목')
    through(notch,0,[
        s([351.873,286.206],[351.682,285.029],34.069),
        s([352.443,286.081],[352.304,285.11],34.075),
        s([352.872,286.122],[352.979,285.121],34.068)],crossing)
    cap(nodes,notch,gap,3,notch['rows'])
    head=extra('park:head','골목')
    split(head,2,[s([357.587,286.44],[353.982,287.599],34.096)],crossing)
    cap(nodes,head,gap,5,head['rows'])

    shelter=node([355.832,282.83,33.942])
    bench=[[357.51,284.211],[355.328,281.516],[354.351,281.335],
           [353.004,282.926],[353.805,283.486],[356.331,284.038],[357.141,284.043]]
    coast=extra('park:shore','골목')
    through(coast,2,[
        s([350.68,283.472],[348.379,282.345],34.035),
        s([351.092,283.016],[348.778,281.47],34.008),
        s([351.546,282.79],[349.416,280.712],33.994),
        s([351.98,282.655],[350.201,280.225],33.965),
        s([352.382,282.684],[351.043,280.042],33.942),
        s([352.749,282.773],[351.893,280.263],33.927),
        s([352.896,282.846],[352.972,280.936],33.93)],shelter)
    cap(nodes,coast,bench,2,coast['rows'])
    # N007 h090: the worn line itself is thinner. The walkable edge
    # includes the low grass either side of the lamp approach.
    short=extra('park:lamp','골목')
    cross=junction(g,nodes[crossing],gap,'N007 h090 h135 / lamp and dirt track estimated',[0,3,5])
    cross(short,0,[s([356.842,284.626],[356.146,284.644],34.0)],shelter)
    cap(nodes,short,bench,5,short['rows'])
    end=junction(g,nodes[shelter],bench,'N006 h180 N007 h135 / pavilion apron estimated',[0,2,5])
    end(low,0,[
        s([358.135,283.938],[355.808,281.608],33.874),
        s([359.053,283.706],[356.408,281.781],33.87),
        s([360.277,283.578],[358.005,281.606],33.874),
        s([361.485,283.566],[359.948,281.53],33.875),
        s([362.418,283.643],[361.817,281.626],33.88),
        s([363.357,283.857],[363.74,281.891],33.88),
        s([364.271,284.244],[365.045,282.228],33.866),
        s([364.998,284.529],[366.249,282.864],33.85),
        s([365.34,284.755],[367.19,283.674],33.846),
        s([365.354,285.454],[367.853,284.582],33.837),
        s([365.23,286.317],[368.219,285.593],33.825),
        s([365.028,287.235],[368.538,286.837],33.806),
        s([365.102,287.992],[368.591,287.42],33.798),
        s([365.441,288.54],[368.642,287.931],33.789),
        s([366.131,289.062],[368.68,288.205],33.775),
        s([366.764,289.507],[368.87,289.137],33.76)],turn)
    cap(nodes,low,drains,2,low['rows'])
    low['source']='field: N006 h135 h180 / N007 h045 h090 h135, turn and clearances estimated'

    # N006 h135 level, checked against h090. The stone side is visible
    # but the dips below the lips and outer ends under ivy are hidden.
    # Fit the run along the wall using separate DEM-constrained levels.
    steps=extra('park:exit-east','계단')
    flight=[
        s([371.444,289.411],[370.14,289.233],33.582,1),
        s([371.445,289.088],[370.17,288.929],33.428,1),
        s([371.462,288.772],[370.226,288.613],33.276,1),
        s([371.449,288.417],[370.277,288.279],33.125,1),
        s([371.432,288.016],[370.312,287.875],32.966,1),
        s([371.372,287.592],[370.339,287.521],32.798,1),
        s([371.521,287.096],[370.467,287.152],32.759),
        s([371.861,286.536],[370.696,286.683],32.719),
        s([372.17,285.962],[370.999,285.932],32.688),
        s([372.385,285.208],[371.297,285.068],32.647),
        s([372.542,284.337],[371.457,284.197],32.61)]
    fork=junction(g,nodes[turn],drains,'N006 h090 h135 wall / ivy and DEM1 drop estimated',[0,2,4])
    fork(steps,0,flight,node(flight[-1]))
    # Ground near the northern hedge rises above the drains.
    steps.pop('junction')
    levels=[33.748,33.748,33.76,33.76,34.04,34.04,34.195,34.225,34.212,
            34.178,34.116,34.027,33.963,33.909,33.872,33.826,33.784,33.759]
    steps['rows'][1][2]=levels[0]
    low['rows'][-2][2]=levels[2]
    east['rows'][-2][2]=levels[4]
    steps.update(paving=[[*p,z] for p,z in zip(drains,levels,strict=True)],
                 paving_center=nodes[turn],paving_sides=[i for i in range(len(drains)) if i not in (0,2,4)])
    steps.update(steps=sum(r[7] for r in flight),
                 source=steps['source']+' / beyond rail unverified')
