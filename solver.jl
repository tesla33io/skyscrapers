# NxN squre, brute force is bad, ? n = 6 -> possible rows = 6! = 720 ->
# guessing all rows = 720^6 = aprox. 139 billion DX
# philosophy: use structure to shrink the space (LinAlg)
#
# strategy: generate possible rows -> label them -> when building a solution check
#           for valid labels according to the clues from pre-generated options
#           (will reduce the amount of tries for each row) -> check if columns are
#           valid too
#
#           Keep the solution grid as an array of valid rows, this will help with
#           elimination in case a column is invalid
#
# INPUT: num > 0

const N = 4

mutable struct Row
    value::Vector{Int32}
    left_visible::Int32
    right_visible::Int32
end


function visible_count(v::AbstractVector{Int32})::Int32
    mx::Int32 = 0
    vis::Int32 = 0
    for x in v
        if x > mx
            mx = x
            vis += 1
        end
    end
    return vis
end


# Checks how many buildings are visible from left and from right
function label_row(row::Vector{Int32})::Row
    ret::Row = Row(copy(row), 0, 0)
    ret.left_visible = visible_count(row)
    ret.right_visible = visible_count(reverse(row))
    return ret
end


function generate_permutations!(curr_perm::Vector{Int32}, used::Vector{Bool}, results::Vector{Row})
    if length(curr_perm) == N
        row::Row = label_row(curr_perm)
        push!(results, row)
        return
    end

    for i = 1:N
        if !used[i]
            used[i] = true
            push!(curr_perm, i)
            generate_permutations!(curr_perm, used, results)
            pop!(curr_perm)
            used[i] = false
        end
    end
end
# Generate a list of all possible row (labeled) combinations of length N of buildings

function generate_candidates()::Vector{Row}
    candidates::Vector{Row} = Row[]
    perm::Vector{Int32} = Int32[]
    used::Vector{Bool} = zeros(Bool, N)
    generate_permutations!(perm, used, candidates)
    return candidates
end

function solve_rows!(grid::Matrix{Int32}, solution::Vector{Matrix{Int32}}, clues::Vector{Int32}, row_idx::Int32)::Bool
    if row_idx > N
        for col = 1:N
            col_view = @view grid[:, col]
            top_clue::Int32 = clues[col]
            bottom_clue::Int32 = clues[N + col]
            if visible_count(col_view) != top_clue || visible_count(reverse(col_view)) != bottom_clue
                return false
            end
        end
        return true
    end

    for candidate_idx = 1:size(solution[row_idx], 1)
        grid[row_idx, :] = solution[row_idx][candidate_idx, :]
        valid_prefix::Bool = true

        for col = 1:N
            seen::Vector{Bool} = zeros(Bool, N)
            for r = 1:row_idx
                v::Int32 = grid[r, col]
                if seen[v]
                    valid_prefix = false
                    break
                end
                seen[v] = true
            end
            if !valid_prefix
                break
            end

            top_clue::Int32 = clues[col]
            col_prefix = @view grid[1:row_idx, col]
            top_visible_now::Int32 = visible_count(col_prefix)
            # Prune if we already exceeded the top clue or can no longer reach it.
            if top_visible_now > top_clue || top_visible_now + (N - row_idx) < top_clue
                valid_prefix = false
                break
            end
        end

        if valid_prefix && solve_rows!(grid, solution, clues, Int32(row_idx + 1))
            return true
        end
    end

    return false
end

function rows_to_matrix(rows::Vector{Vector{Int32}})::Matrix{Int32}
    if isempty(rows)
        return Matrix{Int32}(undef, 0, N)
    end
    ret::Matrix{Int32} = Matrix{Int32}(undef, length(rows), N)
    for (i, row) in enumerate(rows)
        ret[i, :] = row
    end
    return ret
end


# INPUT: "col1up col2up col3up col4up col1down col2down col3down col4down \
#         row1left row2left row3left row4left row1right row2right row3right row4right"
function julia_main()
    if length(ARGS) != 1
        println(stderr, "Usage: julia solver.jl <col1up col2up col3up col4up col1down \
                col2down col3down col4down row1left row2left \
                row3left row4left row1right row2right row3right row4right>")
        return
    end

    raw_clues::Vector{String} = split(ARGS[1], " ")
    clues::Vector{Int32} = Int32[]
    counter::Int32 = 0
    for clue in raw_clues
        try
            push!(clues, parse(Int32, clue))
        catch
            println(stderr, "Unexpected error occured during input parsing. Make sure to \
                    put only numbers as one argument enclosed \
                    by quitation marks as input to the program")
            exit(1)
        end
        counter += 1
    end

    if counter != N*N
        println(stderr, "Error: wrong number of clues given. Try again")
        exit(1)
    end

    candidates::Vector{Row} = generate_candidates()
    # One matrix per puzzle row: each matrix row is one valid candidate row
    solution::Vector{Matrix{Int32}} = [Matrix{Int32}(undef, 0, N) for _ in 1:N]

    # Checking side clues
    for i = 1:N
        left_clue::Int32 = clues[(2 * N) + i]
        right_clue::Int32 = clues[(3 * N) + i]
        valid_rows::Vector{Vector{Int32}} = [
                                             row.value for row in candidates
                                             if row.left_visible == left_clue && row.right_visible == right_clue
                                            ]
        solution[i] = rows_to_matrix(valid_rows)
    end

    for i = 1:N
        if size(solution[i], 1) == 0
            println(stderr, "No valid candidates for row ", i)
            exit(1)
        end
    end

    grid::Matrix{Int32} = Matrix{Int32}(undef, N, N)
    if !solve_rows!(grid, solution, clues, Int32(1))
        println(stderr, "No solution satisfies all clues")
        exit(1)
    end

    for i = 1:N
        println(join(grid[i, :], " "))
    end
end


julia_main()
