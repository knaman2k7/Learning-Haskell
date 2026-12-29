import Control.Monad.State
import Control.Monad (replicateM, liftM2)


-- Context
type Seed = Int
type Rand a = State Seed a

nextRandom :: Rand Int
nextRandom = do
  s <- get
  let newSeed = (5*s + 3) `mod` 16
  put newSeed
  return newSeed

-- --------------


-- Question 1
increment :: State Int Int
increment = do
    x <- get
    modify (+1)
    return x


-- Question 2
deposit :: Int -> State Int ()
deposit n = modify (+n)

withdraw :: Int -> State Int Bool
withdraw n = do
    currentBalance <- get
    case currentBalance > n of
        True -> do
            put (currentBalance-n)
            return True
        _ -> do
            return False



-- Question 3
nextFib :: State (Int,Int) Int
nextFib = do
    (a,b) <- get
    put (b,a+b)
    return a

fibs :: Int -> [Int]
fibs n = evalState (replicateM n nextFib) (0,1)
    


-- Question 4
randomR :: (Int,Int) -> Rand Int
randomR (lo,hi) = do
    x <- nextRandom
    return (lo + x `mod` (hi-lo+1))


pick :: [a] -> Rand a
pick vals = do
    rand <- randomR (0, length vals - 1)
    return (vals !! rand)


rollPair :: Rand (Int,Int)
rollPair = liftM2 (,) (pick [0..6]) (pick [0..6])


main :: IO ()
main = print $ runState rollPair 7