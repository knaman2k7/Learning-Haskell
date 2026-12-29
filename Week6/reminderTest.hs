import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import Data.List (foldl')
import Data.Monoid (Sum(..), Product(..))
import Control.Monad (guard, join)
import GHC.Internal.Text.ParserCombinators.ReadPrec (step)
import GHC.Exts.Heap.Closures (GenStackFrame(result), GenClosure (n_args))

data Tree a
    = Tip
    | Node (Tree a) a (Tree a)
    deriving (Eq, Show)

exampleTree :: Tree Int
exampleTree =
    Node
        (Node Tip 3 Tip)
        8
        (Node (Node Tip 11 Tip) 14 Tip)

type Name = String
type Course = String
type Mark = Int

type Student = (Name, Course, Mark)

students :: [Student]
students =
    [ ("Alice", "Maths", 78)
    , ("Ben", "Computing", 65)
    , ("Alice", "Computing", 92)
    , ("Ben", "Maths", 81)
    , ("Charlie", "Maths", 45)
    ]

type Results = Map (Name, Course) Mark



partitionBy :: (a -> Bool) -> [a] -> ([a], [a])
partitionBy pred xs = foldr step ([],[]) xs
    where
        step x (ts,fs)
            | pred x = (x:ts,fs)
            | otherwise = (ts,x:fs)


finalBalance :: Int -> [Int] -> Int
finalBalance start = foldl' step start
    where
        step cur new
            | cur + new < 0 = cur
            | otherwise = cur + new


totalMarks :: [Student] -> Map Name Int
totalMarks students = foldl step Map.empty students
    where
        step curMap (name,_,score) = Map.insertWith (+) name score curMap


reduce :: Monoid a => [a] -> a
reduce xs = foldl (<>) mempty xs


instance Functor Tree where
    fmap _ Tip = Tip
    fmap f (Node tl v tr) = Node (fmap f tl) (f v) (fmap f tr)


foldTree :: (b -> a -> b -> b) -> b -> Tree a -> b
foldTree _ base Tip = base
foldTree f base (Node tl v tr) = f (foldTree f base tl) v (foldTree f base tr)


treeHeight :: Tree a -> Int
treeHeight tree = foldTree step 0 tree
    where
        step left _ right = 1 + max left right

treeSize :: Tree a -> Int
treeSize tree = foldTree (\l _ r -> 1 + l + r) 0 tree

flatten :: Tree a -> [a]
flatten tree = foldTree (\l c r -> l ++ [c] ++ r) [] tree


buildResults :: [Student] -> Results
buildResults students = foldl step Map.empty students
    where
        step curMap (name,course,score) = Map.insert (name,course) score curMap


averageMark :: Results -> Name -> Course -> Course -> Maybe Double
averageMark results name c1 c2 = do
    r1 <- Map.lookup (name, c1) results
    r2 <- Map.lookup (name, c2) results
    let avgMarks = (fromIntegral r1+ fromIntegral r2)/2
    pure avgMarks


safeDiv :: Int -> Int -> Maybe Int
safeDiv n d
    | d == 0 = Nothing
    | otherwise = Just (n `div` d)


calculate :: Int -> Int -> Int -> Maybe Int
calculate a b c = (safeDiv b c) >>= (\n -> safeDiv a n)

calculateDo :: Int -> Int -> Int -> Maybe Int
calculateDo a b c = do
    n <- safeDiv b c
    p <- safeDiv a n
    pure p


validPairs :: [Int] -> [Int] -> [(Int, Int)]
validPairs xs ys = do
    x <- xs
    y <- ys
    guard(x < y)
    guard( (x+y) `mod` 2 == 0)
    pure (x,y)


-- prediction
-- [ (1,1), (1,10), (2,2), (2,20), (3,3), (3,30) ]

main :: IO ()
main = print (
    validPairs [1,2,3] [3,4,5])



